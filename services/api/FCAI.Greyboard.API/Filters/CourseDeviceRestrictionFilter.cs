using System.Security.Claims;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Microsoft.AspNetCore.Mvc.Filters;

namespace Greyboard.API.Filters;

/// <summary>
/// Enforces single-device binding across all course-scoped endpoints for accepted students
/// whenever the target course has <see cref="Course.RestrictToSingleDevice"/> enabled.
/// </summary>
public sealed class CourseDeviceRestrictionFilter : IAsyncActionFilter
{
    private static readonly HashSet<string> ExemptCourseControllerActions = new(StringComparer.OrdinalIgnoreCase)
    {
        "JoinCourse",
        "LeaveCourse",
        "CreateCourse",
        "GetEnrolledCourses",
        "GetAllPublicCourses",
        "GetArchivedCourses"
    };

    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IClientDeviceContext _clientDeviceContext;

    public CourseDeviceRestrictionFilter(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IClientDeviceContext clientDeviceContext)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _clientDeviceContext = clientDeviceContext;
    }

    public async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
    {
        var user = context.HttpContext.User;
        if (user?.Identity?.IsAuthenticated != true)
        {
            await next();
            return;
        }

        if (user.IsInRole("Admin") || user.IsInRole("SuperAdmin"))
        {
            await next();
            return;
        }

        if (!TryResolveCourseId(context, out var courseId))
        {
            await next();
            return;
        }

        var userIdClaim = user.FindFirst(SystemConstants.ClaimTypes.UserId)?.Value
            ?? user.FindFirst(ClaimTypes.NameIdentifier)?.Value;

        if (string.IsNullOrWhiteSpace(userIdClaim) || !Guid.TryParse(userIdClaim, out var userId))
        {
            await next();
            return;
        }

        var cancellationToken = context.HttpContext.RequestAborted;
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdAsync(courseId, cancellationToken);

        if (course is null || course.IsDeleted || !course.RestrictToSingleDevice || course.CreatorId == userId)
        {
            await next();
            return;
        }

        var enrollment = await _enrollmentRepository.GetEnrollmentAsync(courseId, userId, cancellationToken);
        if (enrollment is null ||
            enrollment.IsDeleted ||
            enrollment.EnrollmentStatus != EnrollmentStatus.Accepted ||
            enrollment.Role != CourseRole.Student)
        {
            await next();
            return;
        }

        var currentDeviceId = _clientDeviceContext.DeviceId;
        if (string.IsNullOrWhiteSpace(currentDeviceId))
        {
            throw new ForbiddenException(
                "This course is restricted to a single registered device. Please refresh or update your Greyboard client and try again.");
        }

        if (string.IsNullOrWhiteSpace(enrollment.BoundDeviceId))
        {
            var trackedEnrollment = await _enrollmentRepository.GetEnrollmentForUpdateAsync(courseId, userId, cancellationToken);
            if (trackedEnrollment is not null && string.IsNullOrWhiteSpace(trackedEnrollment.BoundDeviceId))
            {
                trackedEnrollment.BindDevice(
                    currentDeviceId,
                    _clientDeviceContext.DeviceName,
                    _clientDeviceContext.ClientPlatform);
                await _unitOfWork.SaveChangesAsync(cancellationToken);
            }

            await next();
            return;
        }

        if (!string.Equals(enrollment.BoundDeviceId, currentDeviceId, StringComparison.Ordinal))
        {
            var boundLabel = !string.IsNullOrWhiteSpace(enrollment.BoundDeviceName)
                ? $"{enrollment.BoundDeviceName} ({enrollment.BoundDevicePlatform ?? "Registered Device"})"
                : (enrollment.BoundDevicePlatform ?? "your original device");

            throw new ForbiddenException(
                $"Access denied: this course is locked to the device you joined from ({boundLabel}). Open this course on that device or ask your instructor to reset your bound device.");
        }

        await next();
    }

    private static bool TryResolveCourseId(ActionExecutingContext context, out Guid courseId)
    {
        courseId = Guid.Empty;

        if (context.RouteData.Values.TryGetValue("courseId", out var rawCourseId) &&
            Guid.TryParse(rawCourseId?.ToString(), out courseId))
        {
            return true;
        }

        if (context.ActionArguments.TryGetValue("courseId", out var argCourseId) &&
            argCourseId is Guid typedCourseId && typedCourseId != Guid.Empty)
        {
            courseId = typedCourseId;
            return true;
        }

        var controller = context.RouteData.Values["controller"]?.ToString();
        var action = context.RouteData.Values["action"]?.ToString();

        if (string.Equals(controller, "Course", StringComparison.OrdinalIgnoreCase) &&
            !string.IsNullOrWhiteSpace(action) &&
            !ExemptCourseControllerActions.Contains(action) &&
            context.RouteData.Values.TryGetValue("id", out var rawId) &&
            Guid.TryParse(rawId?.ToString(), out courseId))
        {
            return true;
        }

        return false;
    }
}

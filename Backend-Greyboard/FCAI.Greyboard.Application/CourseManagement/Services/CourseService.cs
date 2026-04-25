using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Enums;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
using Microsoft.Extensions.Logging;

namespace Greyboard.Application.CourseManagement.Services;

public class CourseService : ICourseService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly ILogger<CourseService> _logger;

    public CourseService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        ILogger<CourseService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _logger = logger;
    }

    public async Task<GetCourseResponse> GetCourseByIdAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdAsync(courseId, cancellationToken);

        if (course is null)
            throw NotFoundException.ForEntity<Course>(courseId);

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

        var userRole = await ResolveUserRoleAsync(course, userId, cancellationToken);

        return GetCourseResponse.FromCourse(course, userRole);
    }

    public async Task<GetCourseResponse> UpdateCourseByIdAsync(Guid courseId, Guid userId, UpdateCourseRequest request, CancellationToken cancellationToken = default)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdForUpdateAsync(courseId, cancellationToken);

        if (course is null)
            throw NotFoundException.ForEntity<Course>(courseId);

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

        if (course.CreatorId != userId)
            throw new ForbiddenException("Only the course creator can update this course.");

        course.Update(
            request.CourseName,
            request.CourseCode,
            request.Description,
            request.CoverImageUrl,
            request.Visibility,
            request.MaxStudents,
            request.AllowWaitlist,
            request.SpecifiedDomain,
            request.IdGenType,
            request.CoursePolicy,
            request.GradingPolicy);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return GetCourseResponse.FromCourse(course, CourseUserRole.Creator);
    }

    public async Task LeaveCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await _unitOfWork.Repository<Course, Guid>().GetByIdForUpdateAsync(courseId, ct);

            if (course is null)
                throw NotFoundException.ForEntity<Course>(courseId);

            if (course.IsDeleted)
                throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

            if (course.CreatorId == userId)
                throw new ForbiddenException("The course creator cannot leave the course.");

            var enrollment = await _enrollmentRepository.GetEnrollmentForUpdateAsync(courseId, userId, ct);

            if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted)
                throw new ForbiddenException("You are not an active member of this course.");

            enrollment.Leave();

            if (enrollment.Role == CourseRole.Student)
                course.DecrementEnrollmentCount();

            await _unitOfWork.SaveChangesAsync(ct);
        }, cancellationToken);
    }

    public async Task DeleteCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdForUpdateAsync(courseId, cancellationToken);

        if (course is null)
            throw NotFoundException.ForEntity<Course>(courseId);

        if (course.CreatorId != userId)
            throw new ForbiddenException("Only the course creator can delete this course.");

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseAlreadyDeleted", "This course has already been deleted.");

        course.MarkAsDeleted(userId.ToString());

        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    private async Task<CourseUserRole> ResolveUserRoleAsync(Course course, Guid userId, CancellationToken cancellationToken)
    {
        if (course.CreatorId == userId)
            return CourseUserRole.Creator;

        var enrollment = await _enrollmentRepository.GetEnrollmentAsync(course.Id, userId, cancellationToken);

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted)
            throw new ForbiddenException("You do not have permission to access this course.");

        return enrollment.Role switch
        {
            CourseRole.Instructor => CourseUserRole.Instructor,
            _ => CourseUserRole.Student
        };
    }
}


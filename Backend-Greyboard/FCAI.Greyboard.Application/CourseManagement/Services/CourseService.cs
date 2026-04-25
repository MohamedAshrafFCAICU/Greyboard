using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Enums;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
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
    private readonly ICourseRepository _courseRepository;
    private readonly ILogger<CourseService> _logger;

    public CourseService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        ICourseRepository courseRepository,
        ILogger<CourseService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _courseRepository = courseRepository;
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

        var wasWaitlistEnabled = course.AllowWaitlist;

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

        // Handle waitlist to no-waitlist transition
        if (wasWaitlistEnabled && !request.AllowWaitlist)
        {
            await HandleWaitlistDisablingAsync(course, request.MaxStudents, userId, cancellationToken);
        }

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

    public async Task<List<CourseListItemResponse>> GetEnrolledCoursesAsync(Guid userId, string? search = null, CancellationToken cancellationToken = default)
    {
        var projections = await _courseRepository.GetEnrolledCoursesAsync(userId, search, cancellationToken);

        return projections
            .Select(p => CourseListItemResponse.FromProjection(p, ResolveRoleFromProjection(p, userId)))
            .ToList();
    }

    public async Task<PaginatedResponse<CourseListItemResponse>> GetAllPublicCoursesAsync(Guid userId, string? search, int pageIndex, int pageSize, CancellationToken cancellationToken = default)
    {
        var (items, totalCount) = await _courseRepository.GetPublicCoursesNotEnrolledAsync(userId, search, pageIndex, pageSize, cancellationToken);

        var mapped = items
            .Select(p => CourseListItemResponse.FromProjection(p, null))
            .ToList();

        return PaginatedResponse<CourseListItemResponse>.Create(mapped, pageIndex, pageSize, totalCount);
    }

    public async Task<List<CourseListItemResponse>> GetArchivedCoursesAsync(Guid userId, string? search = null, CancellationToken cancellationToken = default)
    {
        var projections = await _courseRepository.GetArchivedEnrolledCoursesAsync(userId, search, cancellationToken);

        return projections
            .Select(p => CourseListItemResponse.FromProjection(p, ResolveRoleFromProjection(p, userId)))
            .ToList();
    }

    public async Task<GetCourseEnrollmentsResponse> GetCourseEnrollmentsAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdAsync(courseId, cancellationToken);

        if (course is null)
            throw NotFoundException.ForEntity<Course>(courseId);

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

        await ResolveUserRoleAsync(course, userId, cancellationToken);

        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);

        return BuildEnrollmentsResponse(enrollments, course);
    }

    public async Task<GetWaitingListResponse> GetWaitingListAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdAsync(courseId, cancellationToken);

        if (course is null)
            throw NotFoundException.ForEntity<Course>(courseId);

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

        if (course.CreatorId != userId)
            throw new ForbiddenException("Only the course creator can view the waiting list.");

        if (!course.AllowWaitlist)
            throw new BusinessRuleException("WaitlistDisabled", "Waitlist is not enabled for this course.");

        var pendingEnrollments = await _enrollmentRepository.GetPendingEnrollmentsAsync(courseId, cancellationToken);

        return new GetWaitingListResponse
        {
            PendingRequests = pendingEnrollments.Select(p => new WaitingListItemResponse
            {
                FirstName = p.FirstName,
                LastName = p.LastName,
                Email = p.Email,
                ProfilePicUrl = p.ProfilePicUrl,
                StudentIdInCourse = p.StudentIdInCourse,
                RequestedAt = p.RequestedAt
            }).ToList()
        };
    }

    private static GetCourseEnrollmentsResponse BuildEnrollmentsResponse(List<EnrollmentMemberProjection> enrollments, Course course)
    {
        var items = enrollments.Select(e => new CourseEnrollmentItemResponse
        {
            FirstName = e.FirstName,
            LastName = e.LastName,
            Email = e.Email,
            ProfilePicUrl = e.ProfilePicUrl,
            StudentIdInCourse = e.StudentIdInCourse,
            Role = e.Role == CourseRole.Instructor ? "Instructor" : "Student",
            EnrollmentRequestedAt = e.EnrollmentRequestedAt
        }).ToList();

        return new GetCourseEnrollmentsResponse
        {
            NumberOfStudents = course.NumberOfStudentsEnrolled,
            Enrollments = items
        };
    }

    private static CourseUserRole ResolveRoleFromProjection(CourseListProjection projection, Guid userId)
    {
        if (projection.CreatorId == userId)
            return CourseUserRole.Creator;

        return projection.EnrollmentRole switch
        {
            CourseRole.Instructor => CourseUserRole.Instructor,
            _ => CourseUserRole.Student
        };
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

    private async Task HandleWaitlistDisablingAsync(Course course, int? maxStudents, Guid userId, CancellationToken cancellationToken)
    {
        var pendingEnrollments = await _enrollmentRepository.GetPendingEnrollmentsForUpdateAsync(course.Id, cancellationToken);

        if (pendingEnrollments.Count == 0)
            return;

        if (!maxStudents.HasValue)
        {
            // Accept all pending requests when MaxStudents is null
            foreach (var enrollment in pendingEnrollments)
            {
                enrollment.Accept(userId);
                course.IncrementEnrollmentCount();
            }
        }
        else
        {
            // Accept oldest requests that don't exceed MaxStudents
            var availableSlots = maxStudents.Value - course.NumberOfStudentsEnrolled;

            if (availableSlots > 0)
            {
                var enrollmentsToAccept = pendingEnrollments.Take(availableSlots).ToList();

                foreach (var enrollment in enrollmentsToAccept)
                {
                    enrollment.Accept(userId);
                    course.IncrementEnrollmentCount();
                }

                // Reject the remaining pending enrollments
                var enrollmentsToReject = pendingEnrollments.Skip(availableSlots);

                foreach (var enrollment in enrollmentsToReject)
                {
                    enrollment.Reject(userId, "Course capacity reached. Waitlist has been disabled.");
                }
            }
            else
            {
                // No available slots, reject all pending enrollments
                foreach (var enrollment in pendingEnrollments)
                {
                    enrollment.Reject(userId, "Course capacity reached. Waitlist has been disabled.");
                }
            }
        }
    }
}


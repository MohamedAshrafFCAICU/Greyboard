using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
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
    private readonly IFileStorageService _fileStorageService;
    private readonly ILogger<CourseService> _logger;

    public CourseService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        ICourseRepository courseRepository,
        IFileStorageService fileStorageService,
        ILogger<CourseService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _courseRepository = courseRepository;
        _fileStorageService = fileStorageService;
        _logger = logger;
    }

    public async Task<CreateCourseResponse> CreateCourseAsync(Guid userId, CreateCourseRequest request, Stream? coverImageStream = null, string? coverImageFileName = null, string? coverImageContentType = null, CancellationToken cancellationToken = default)
    {
        string? finalCoverImageUrl = request.CoverImageUrl;

        if (coverImageStream is not null && !string.IsNullOrEmpty(coverImageFileName))
        {
            var storageResult = await _fileStorageService.SaveFileAsync(
                coverImageStream,
                coverImageFileName,
                "courses/covers",
                new FileStorageOptions { ContentType = coverImageContentType, GenerateUniqueName = true },
                cancellationToken);

            if (storageResult.Success)
            {
                finalCoverImageUrl = storageResult.Url ?? storageResult.FilePath;
            }
        }

        return await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var generatedCode = await GenerateUniqueCodeAsync(ct);

            var course = Course.Create(
                userId,
                request.CourseName,
                generatedCode,
                request.IdGenType,
                request.CourseCode,
                request.Description,
                request.MaxStudents,
                request.AllowWaitlist,
                request.SpecifiedDomain,
                request.Visibility,
                finalCoverImageUrl,
                request.CoursePolicy,
                request.GradingPolicy);

            await _unitOfWork.Repository<Course, Guid>().AddAsync(course, ct);

            var enrollment = CourseEnrollment.CreateInstructorAssignment(course.Id, userId, userId);
            await _enrollmentRepository.AddAsync(enrollment, ct);

            await _unitOfWork.SaveChangesAsync(ct);

            return CreateCourseResponse.FromCourse(course);
        }, cancellationToken);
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

    public async Task<GetCourseResponse> UpdateCourseByIdAsync(Guid courseId, Guid userId, UpdateCourseRequest request, Stream? coverImageStream = null, string? coverImageFileName = null, string? coverImageContentType = null, CancellationToken cancellationToken = default)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdForUpdateAsync(courseId, cancellationToken);

        if (course is null)
            throw NotFoundException.ForEntity<Course>(courseId);

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

        if (course.CreatorId != userId)
            throw new ForbiddenException("Only the course creator can update this course.");

        string? finalCoverImageUrl = request.CoverImageUrl;

        if (coverImageStream is not null && !string.IsNullOrEmpty(coverImageFileName))
        {
            var storageResult = await _fileStorageService.SaveFileAsync(
                coverImageStream,
                coverImageFileName,
                "courses/covers",
                new FileStorageOptions { ContentType = coverImageContentType, GenerateUniqueName = true },
                cancellationToken);

            if (storageResult.Success)
            {
                finalCoverImageUrl = storageResult.Url ?? storageResult.FilePath;
            }
        }

        var wasWaitlistEnabled = course.AllowWaitlist;

        course.Update(
            request.CourseName,
            request.CourseCode,
            request.Description,
            finalCoverImageUrl,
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

    private async Task<string> GenerateUniqueCodeAsync(CancellationToken cancellationToken)
    {
        const string chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
        var random = Random.Shared;
        string code;

        do
        {
            code = new string(Enumerable.Range(0, 8)
                .Select(_ => chars[random.Next(chars.Length)])
                .ToArray());
        }
        while (await _unitOfWork.Repository<Course, Guid>()
            .ExistsAsync(c => c.GeneratedCode == code, cancellationToken));

        return code;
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

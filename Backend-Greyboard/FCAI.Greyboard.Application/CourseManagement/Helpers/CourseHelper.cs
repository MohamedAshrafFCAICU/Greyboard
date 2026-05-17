using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;

namespace Greyboard.Application.CourseManagement.Helpers;

public static class CourseHelper
{
    public static async Task<Course> GetCourseOrThrowAsync(IUnitOfWork unitOfWork, Guid courseId, CancellationToken cancellationToken)
    {
        var course = await unitOfWork.Repository<Course, Guid>().GetByIdAsync(courseId, cancellationToken);

        if (course is null)
            throw NotFoundException.ForEntity<Course>(courseId);

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

        return course;
    }

    public static async Task<Course> GetCourseForUpdateOrThrowAsync(IUnitOfWork unitOfWork, Guid courseId, CancellationToken cancellationToken)
    {
        var course = await unitOfWork.Repository<Course, Guid>().GetByIdForUpdateAsync(courseId, cancellationToken);

        if (course is null)
            throw NotFoundException.ForEntity<Course>(courseId);

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

        return course;
    }

    public static async Task<CourseEnrollment?> GetEnrollmentIfNotCreatorAsync(
        ICourseEnrollmentRepository enrollmentRepository, Course course, Guid userId, CancellationToken cancellationToken)
    {
        if (course.CreatorId == userId)
            return null;

        return await enrollmentRepository.GetEnrollmentAsync(course.Id, userId, cancellationToken);
    }

    public static void EnsureCreatorOrInstructorAccess(Course course, Guid userId, CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            return;

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted || enrollment.Role != CourseRole.Instructor)
            throw new ForbiddenException("Only the course creator or instructors can perform this action.");
    }

    public static void EnsureInstructorAccess(Course course, Guid userId, CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            return;

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted || enrollment.Role != CourseRole.Instructor)
            throw new ForbiddenException("Only instructors can manage modules in this course.");
    }

    public static void EnsureEnrolledAccess(Course course, Guid userId, CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            return;

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted)
            throw new ForbiddenException("You do not have permission to access this course.");
    }
}

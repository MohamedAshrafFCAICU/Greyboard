namespace Greyboard.Domain.SharedKernel.Interfaces;

/// <summary>
/// Repository for querying courses a user is enrolled in or has created.
/// Abstracted because CourseEnrollment doesn't extend Entity and can't use IGenericRepository.
/// </summary>
public interface IUserEnrolledCourseRepository
{
    /// <summary>
    /// Gets all course IDs where the user is an accepted member or is the creator.
    /// </summary>
    Task<List<Guid>> GetUserCourseIdsAsync(Guid userId, CancellationToken cancellationToken = default);
}

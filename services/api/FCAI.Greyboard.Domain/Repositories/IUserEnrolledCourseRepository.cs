namespace FCAI.Greyboard.Domain.Repositories;

public interface IUserEnrolledCourseRepository
{
    Task<List<Guid>> GetUserCourseIdsAsync(Guid userId, CancellationToken cancellationToken = default);
}

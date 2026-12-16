using Greyboard.Application.Abstractions.LiveSessions.DTOs;

namespace Greyboard.Application.Abstractions.LiveSessions.Services;

public interface IJitsiTokenProvider
{
    string GetJitsiDomain();
    string FormatRoomName(string rawRoomName);
    string? GenerateJwtIfConfigured(
        Guid userId,
        string displayName,
        string email,
        string rawRoomName,
        bool isModerator,
        bool allowRecording);
}

public interface ILiveSessionService
{
    Task<List<LiveSessionResponse>> GetSessionsAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<LiveSessionResponse> CreateSessionAsync(Guid courseId, Guid userId, CreateLiveSessionRequest request, CancellationToken cancellationToken = default);
    Task<LiveSessionResponse> StartSessionAsync(Guid courseId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default);
    Task<LiveSessionResponse> EndSessionAsync(Guid courseId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default);
    Task DeleteSessionAsync(Guid courseId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default);
    Task<JoinLiveSessionResponse> JoinSessionAsync(Guid courseId, Guid userId, Guid sessionId, JoinLiveSessionRequest request, string? clientHeader, CancellationToken cancellationToken = default);
    Task ReportViolationAsync(Guid courseId, Guid userId, Guid sessionId, ReportLiveSessionViolationRequest request, CancellationToken cancellationToken = default);
    Task<List<LiveSessionViolationResponse>> GetViolationsAsync(Guid courseId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default);
}

using System.Security.Cryptography;
using System.Text;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/internal/plagiarism")]
[AllowAnonymous]
public class PlagiarismCallbackController : ControllerBase
{
    private readonly IPlagiarismResultProcessor _resultProcessor;
    private readonly PlagiarismServiceSettings _settings;
    private readonly ILogger<PlagiarismCallbackController> _logger;

    public PlagiarismCallbackController(
        IPlagiarismResultProcessor resultProcessor,
        PlagiarismServiceSettings settings,
        ILogger<PlagiarismCallbackController> logger)
    {
        _resultProcessor = resultProcessor;
        _settings = settings;
        _logger = logger;
    }

    [HttpPost("callback")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> ReceivePlagiarismResult(
        [FromBody] PlagiarismResultMessage result,
        CancellationToken cancellationToken)
    {
        if (!IsApiKeyValid())
        {
            _logger.LogWarning("Rejected plagiarism webhook callback due to invalid or missing X-API-Key header.");
            return Unauthorized(new { error = "Invalid or missing X-API-Key header." });
        }

        if (result is null || string.IsNullOrWhiteSpace(result.AssignmentId))
        {
            return BadRequest(new { error = "Invalid plagiarism result payload." });
        }

        var processed = await _resultProcessor.ProcessAsync(result, cancellationToken);

        return Ok(new
        {
            received = true,
            assignmentId = result.AssignmentId,
            status = result.Status,
            processed
        });
    }

    private bool IsApiKeyValid()
    {
        if (string.IsNullOrWhiteSpace(_settings.ApiKey))
        {
            return true;
        }

        if (!Request.Headers.TryGetValue("X-API-Key", out var providedValues))
        {
            return false;
        }

        var provided = providedValues.ToString();
        if (string.IsNullOrEmpty(provided))
        {
            return false;
        }

        var expectedBytes = Encoding.UTF8.GetBytes(_settings.ApiKey);
        var providedBytes = Encoding.UTF8.GetBytes(provided);

        return expectedBytes.Length == providedBytes.Length
            && CryptographicOperations.FixedTimeEquals(expectedBytes, providedBytes);
    }
}

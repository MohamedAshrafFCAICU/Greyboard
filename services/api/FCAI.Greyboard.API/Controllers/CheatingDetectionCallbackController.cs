using System.Security.Cryptography;
using System.Text;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/internal/cheating-detection")]
[AllowAnonymous]
public class CheatingDetectionCallbackController : ControllerBase
{
    private readonly ICheatingDetectionResultProcessor _resultProcessor;
    private readonly CheatingDetectionServiceSettings _settings;
    private readonly ILogger<CheatingDetectionCallbackController> _logger;

    public CheatingDetectionCallbackController(
        ICheatingDetectionResultProcessor resultProcessor,
        CheatingDetectionServiceSettings settings,
        ILogger<CheatingDetectionCallbackController> logger)
    {
        _resultProcessor = resultProcessor;
        _settings = settings;
        _logger = logger;
    }

    [HttpPost("callback")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> ReceiveCheatingDetectionResult(
        [FromBody] CheatingDetectionResultMessage result,
        CancellationToken cancellationToken)
    {
        if (!IsApiKeyValid())
        {
            _logger.LogWarning("Rejected cheating detection webhook callback due to invalid or missing X-API-Key header.");
            return Unauthorized(new { error = "Invalid or missing X-API-Key header." });
        }

        if (result is null || result.QuizSubmissionId == Guid.Empty)
        {
            return BadRequest(new { error = "Invalid cheating detection result payload." });
        }

        var processed = await _resultProcessor.ProcessAsync(result, cancellationToken);

        return Ok(new
        {
            received = true,
            quizSubmissionId = result.QuizSubmissionId,
            riskScore = result.RiskScore,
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

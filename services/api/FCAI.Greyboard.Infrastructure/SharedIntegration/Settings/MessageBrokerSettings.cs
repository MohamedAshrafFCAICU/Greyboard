namespace Greyboard.Infrastructure.SharedIntegration.Settings;

public class MessageBrokerSettings
{
    public bool Enabled { get; set; } = true;
    public string HostName { get; set; } = "localhost";
    public int Port { get; set; } = 5672;
    public string UserName { get; set; } = "admin";
    public string Password { get; set; } = "admin";
    public string VirtualHost { get; set; } = "/";
    public string PlagiarismCheckQueueName { get; set; } = "plagiarism-check-queue";
    public string PlagiarismResultQueueName { get; set; } = "plagiarism-result-queue";
    public string CheatingDetectionQueueName { get; set; } = "cheating-detection-queue";
    public string CheatingDetectionResultQueueName { get; set; } = "cheating-detection-result-queue";
}

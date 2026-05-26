using System.Text;
using System.Text.Json;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.Logging;
using RabbitMQ.Client;
using RabbitMQ.Client.Events;

namespace Greyboard.Infrastructure.SharedIntegration.RabbitMQ;

public class RabbitMQMessageBroker : IMessageBroker, IDisposable
{
    private readonly MessageBrokerSettings _settings;
    private readonly ILogger<RabbitMQMessageBroker> _logger;
    private IConnection? _connection;
    private IModel? _channel;
    private readonly object _lock = new();

    public RabbitMQMessageBroker(MessageBrokerSettings settings, ILogger<RabbitMQMessageBroker> logger)
    {
        _settings = settings;
        _logger = logger;
    }

    public void Connect()
    {
        if (_connection?.IsOpen == true)
            return;

        lock (_lock)
        {
            if (_connection?.IsOpen == true)
                return;

            try
            {
                var factory = new ConnectionFactory
                {
                    HostName = _settings.HostName,
                    Port = _settings.Port,
                    UserName = _settings.UserName,
                    Password = _settings.Password,
                    VirtualHost = _settings.VirtualHost,
                    AutomaticRecoveryEnabled = true,
                    NetworkRecoveryInterval = TimeSpan.FromSeconds(10)
                };

                _connection = factory.CreateConnection();
                _channel = _connection.CreateModel();

                _logger.LogInformation("Connected to RabbitMQ at {HostName}:{Port}", _settings.HostName, _settings.Port);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to connect to RabbitMQ");
                throw;
            }
        }
    }

    public void Publish<T>(string queueName, T message)
    {
        EnsureConnected();
        EnsureQueueExists(queueName);

        var body = Serialize(message);
        var properties = _channel!.CreateBasicProperties();
        properties.Persistent = true;
        properties.ContentType = "application/json";

        _channel.BasicPublish(
            exchange: string.Empty,
            routingKey: queueName,
            basicProperties: properties,
            body: body);

        _logger.LogDebug("Published message to queue {QueueName}", queueName);
    }

    public void Subscribe<T>(string queueName, Action<T> handler)
    {
        EnsureConnected();
        EnsureQueueExists(queueName);

        var consumer = new EventingBasicConsumer(_channel);
        consumer.Received += (model, ea) =>
        {
            try
            {
                var message = Deserialize<T>(ea.Body.ToArray());
                handler(message);
                _channel!.BasicAck(ea.DeliveryTag, false);
                _logger.LogDebug("Processed message from queue {QueueName}", queueName);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error processing message from queue {QueueName}", queueName);
                _channel!.BasicNack(ea.DeliveryTag, false, true);
            }
        };

        _channel!.BasicConsume(queue: queueName, autoAck: false, consumer: consumer);
        _logger.LogInformation("Started consuming from queue {QueueName}", queueName);
    }

    private void EnsureConnected()
    {
        if (_connection?.IsOpen != true || _channel?.IsOpen != true)
        {
            Connect();
        }
    }

    private void EnsureQueueExists(string queueName)
    {
        _channel!.QueueDeclare(
            queue: queueName,
            durable: true,
            exclusive: false,
            autoDelete: false,
            arguments: null);
    }

    private byte[] Serialize<T>(T message)
    {
        var options = new JsonSerializerOptions
        {
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase
        };
        var json = JsonSerializer.Serialize(message, options);
        return Encoding.UTF8.GetBytes(json);
    }

    private T Deserialize<T>(byte[] data)
    {
        var json = Encoding.UTF8.GetString(data);
        var options = new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        };
        return JsonSerializer.Deserialize<T>(json, options)!;
    }

    public void Dispose()
    {
        _channel?.Close();
        _channel?.Dispose();
        _connection?.Close();
        _connection?.Dispose();
        _logger.LogInformation("RabbitMQ connection disposed");
    }
}

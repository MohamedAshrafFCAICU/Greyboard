using FluentValidation.AspNetCore;
using Greyboard.API.Extensions;
using Greyboard.DI;
using Greyboard.DI.Extensions;
using Serilog;

var builder = WebApplication.CreateBuilder(args);

Log.Logger = new LoggerConfiguration()
    .ReadFrom.Configuration(builder.Configuration)
    .Enrich.FromLogContext()
    .Enrich.WithProperty("MachineName", Environment.MachineName)
    .WriteTo.Console()
    .WriteTo.File(
        path: "logs/greyboard-.log",
        rollingInterval: RollingInterval.Day,
        retainedFileCountLimit: 30,
        outputTemplate: "{Timestamp:yyyy-MM-dd HH:mm:ss.fff zzz} [{Level:u3}] {Message:lj}{NewLine}{Exception}")
    .CreateLogger();

builder.Host.UseSerilog();

try
{
    Log.Information("Starting Greyboard LMS API");

    builder.Services.AddGreyboardServices(builder.Configuration);
    builder.Services.AddGreyboardCors(builder.Configuration);

    builder.Services.AddControllers();
    
    builder.Services.AddFluentValidationAutoValidation();
    
    builder.Services.AddEndpointsApiExplorer();
    builder.Services.AddSwaggerGen(options =>
    {
        options.SwaggerDoc("v1", new() { Title = "Greyboard LMS API", Version = "v1" });
    });

    var app = builder.Build();

    await PersistenceServiceExtensions.ApplyMigrationsAndSeedDatabaseAsync(app.Services);

    await PersistenceServiceExtensions.SeedRolesAsync(app.Services);

    if (app.Environment.IsDevelopment())
    {
        app.UseSwagger();
        app.UseSwaggerUI();
    }

    app.UseGreyboardMiddleware();
    app.UseGreyboardCors();

    app.UseStaticFiles();
    app.UseHttpsRedirection();
    app.UseAuthentication();
    app.UseAuthorization();

    app.MapGet("/health", () => Results.Ok(new
    {
        status = "Healthy",
        service = "Greyboard LMS API",
        environment = app.Environment.EnvironmentName,
        timestamp = DateTime.UtcNow
    }));

    app.MapControllers();

    app.Run();
}
catch (Exception ex)
{
    Log.Fatal(ex, "Application terminated unexpectedly");
}
finally
{
    Log.CloseAndFlush();
}
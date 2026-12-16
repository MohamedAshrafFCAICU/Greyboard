using Greyboard.Application.Abstractions.Announcement.Services;
using Greyboard.Application.Abstractions.Calendar.Services;
using Greyboard.Application.Abstractions.Classwork.Services;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.LiveSessions.Services;
using Greyboard.Application.Announcement.Services;
using Greyboard.Application.LiveSessions.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Calendar.Services;
using Greyboard.Application.Classwork.Services;
using Greyboard.Application.CourseManagement.Services;
using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Application.Notifications.Services;
using Greyboard.Infrastructure.Persistence.Context;
using Greyboard.Infrastructure.Persistence.Identity;
using Greyboard.Infrastructure.Persistence.Repositories;
using Greyboard.Infrastructure.Persistence.UnitOfWork;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using System.IO;
using FCAI.Greyboard.Domain.Repositories;

namespace Greyboard.DI.Extensions;


public static class PersistenceServiceExtensions
{
    public static IServiceCollection AddPersistenceServices(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        var connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("Connection string 'DefaultConnection' not found.");

        services.AddDbContext<ApplicationDbContext>(options =>
        {
            options.UseSqlServer(connectionString, sqlOptions =>
            {
                sqlOptions.MigrationsAssembly(typeof(ApplicationDbContext).Assembly.FullName);
                sqlOptions.EnableRetryOnFailure(
                    maxRetryCount: 3,
                    maxRetryDelay: TimeSpan.FromSeconds(30),
                    errorNumbersToAdd: null);
                sqlOptions.CommandTimeout(30);
            });

#if DEBUG
            options.EnableSensitiveDataLogging();
            options.EnableDetailedErrors();
#endif
        });

        services.AddIdentity<ApplicationUser, IdentityRole<Guid>>(options =>
        {
            options.Password.RequireDigit = true;
            options.Password.RequireLowercase = true;
            options.Password.RequireUppercase = true;
            options.Password.RequireNonAlphanumeric = true;
            options.Password.RequiredLength = 8;

            options.Lockout.DefaultLockoutTimeSpan = TimeSpan.FromMinutes(15);
            options.Lockout.MaxFailedAccessAttempts = 5;
            options.Lockout.AllowedForNewUsers = true;

            options.User.RequireUniqueEmail = true;

            options.SignIn.RequireConfirmedEmail = true;
        })
        .AddEntityFrameworkStores<ApplicationDbContext>()
        .AddDefaultTokenProviders();


        services.Configure<JwtSettings>(configuration.GetSection("JwtSettings"));

 
        services.AddScoped<IUnitOfWork, UnitOfWork>();

        services.AddScoped<IIdentityService, IdentityService>();

        services.AddScoped<ICourseEnrollmentRepository, CourseEnrollmentRepository>();
        services.AddScoped<ICourseRepository, CourseRepository>();
        services.AddScoped<IQuizRepository, QuizRepository>();
        services.AddScoped<IAttendanceRepository, AttendanceRepository>();
        services.AddScoped<IGradeRepository, GradeRepository>();
        services.AddScoped<ICourseService, CourseService>();
        services.AddScoped<IEnrollmentService, EnrollmentService>();
        services.AddScoped<IMaterialModuleService, MaterialModuleService>();
        services.AddScoped<ICourseMaterialService, CourseMaterialService>();
        services.AddScoped<IAssignmentService, AssignmentService>();
        services.AddScoped<IQuizService, QuizService>();
        services.AddScoped<IViolationCaptureService, ViolationCaptureService>();
        services.AddScoped<IAttendanceService, AttendanceService>();
        services.AddScoped<IGradeService, GradeService>();
        services.AddScoped<IAnnouncementService, AnnouncementService>();
        services.AddScoped<ILiveSessionService, LiveSessionService>();
        services.AddScoped<ICourseCalendarService, CourseCalendarService>();
        services.AddScoped<IUserCalendarService, UserCalendarService>();
        services.AddScoped<IUserEnrolledCourseRepository, UserEnrolledCourseRepository>();
        
        services.AddScoped<INotificationRepository, NotificationRepository>();
        services.AddScoped<INotificationService, NotificationService>();


        services.AddScoped<Greyboard.Application.Abstractions.Admin.Services.IAdminService, Greyboard.Infrastructure.Persistence.Admin.AdminService>();
        services.AddScoped<Greyboard.Application.Abstractions.Admin.Services.IAuditLogger, Greyboard.Infrastructure.Persistence.Admin.AdminService>();

        return services;
    }

    public static async Task SeedRolesAsync(IServiceProvider serviceProvider)
    {
        using var scope = serviceProvider.CreateScope();
        var roleManager = scope.ServiceProvider.GetRequiredService<RoleManager<IdentityRole<Guid>>>();
        var userManager = scope.ServiceProvider.GetRequiredService<UserManager<ApplicationUser>>();

        string[] roles = [SystemConstants.Roles.Admin, SystemConstants.Roles.User, SystemConstants.Roles.Instructor, SystemConstants.Roles.Student, SystemConstants.Roles.TeachingAssistant];

        foreach (var role in roles)
        {
            if (!await roleManager.RoleExistsAsync(role))
            {
                await roleManager.CreateAsync(new IdentityRole<Guid> { Name = role });
            }
        }

        var adminEmail = "admin@greyboard.com";
        var adminUser = await userManager.FindByEmailAsync(adminEmail);
        if (adminUser == null)
        {
            adminUser = new ApplicationUser
            {
                UserName = adminEmail,
                Email = adminEmail,
                FirstName = "System",
                LastName = "Administrator",
                Title = "Admin",
                EmailConfirmed = true,
                CreatedOn = DateTime.UtcNow
            };

            var result = await userManager.CreateAsync(adminUser, "AdminPassword123!");
            if (result.Succeeded)
            {
                await userManager.AddToRoleAsync(adminUser, SystemConstants.Roles.Admin);
            }
        }
    }

    public static async Task ApplyMigrationsAndSeedDatabaseAsync(IServiceProvider serviceProvider)
    {
        using var scope = serviceProvider.CreateScope();
        var services = scope.ServiceProvider;

        var context = services.GetRequiredService<ApplicationDbContext>();
        var configuration = services.GetRequiredService<IConfiguration>();
        var logger = services.GetRequiredService<ILoggerFactory>().CreateLogger("DatabaseInitialization");

        var applyMigrations = configuration.GetValue<bool>("DatabaseInitialization:ApplyMigrations", true);
        var applySeeds = configuration.GetValue<bool>("DatabaseInitialization:ApplySeeds", true);
        var seedsPath = configuration.GetValue<string>("DatabaseInitialization:SeedsPath", "Seeds");

        if (applyMigrations)
        {
            try
            {
                logger.LogInformation("Applying database migrations...");
                await context.Database.MigrateAsync();
                logger.LogInformation("Database migrations applied successfully.");
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "An error occurred while applying the database migrations.");
                throw;
            }
        }

        if (applySeeds)
        {
            try
            {
                string targetSeedsPath;
                if (Path.IsPathRooted(seedsPath))
                {
                    targetSeedsPath = seedsPath;
                }
                else
                {
                    targetSeedsPath = Path.GetFullPath(Path.Combine(Directory.GetCurrentDirectory(), seedsPath));
                }

                if (Directory.Exists(targetSeedsPath))
                {
                    logger.LogInformation("Found Seeds directory at {SeedsPath}. Executing SQL seed scripts...", targetSeedsPath);
                    var sqlFiles = Directory.GetFiles(targetSeedsPath, "*.sql");

                    var connection = context.Database.GetDbConnection();
                    var shouldClose = connection.State != System.Data.ConnectionState.Open;
                    if (shouldClose)
                    {
                        await connection.OpenAsync();
                    }

                    try
                    {
                        foreach (var file in sqlFiles)
                        {
                            logger.LogInformation("Executing seed script: {FileName}", Path.GetFileName(file));
                            var sql = await File.ReadAllTextAsync(file);
                            using var command = connection.CreateCommand();
                            command.CommandText = sql;
                            await command.ExecuteNonQueryAsync();
                        }
                    }
                    finally
                    {
                        if (shouldClose)
                        {
                            await connection.CloseAsync();
                        }
                    }
                    logger.LogInformation("Finished executing SQL seed scripts.");
                }
                else
                {
                    logger.LogWarning("Seeds directory not found at {SeedsPath}. Skipping SQL seeds execution.", targetSeedsPath);
                }
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "An error occurred while executing the database seed scripts.");
                throw;
            }
        }
    }
}
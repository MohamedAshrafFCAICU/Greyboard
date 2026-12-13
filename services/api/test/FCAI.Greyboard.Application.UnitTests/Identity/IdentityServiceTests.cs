using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using Moq;
using Xunit;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Greyboard.Domain.Entities.UserManagement;
using FCAI.Greyboard.Domain.Repositories;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Infrastructure.Persistence.Identity;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Infrastructure.SharedKernel.Email;
using MockQueryable.Moq;

namespace FCAI.Greyboard.Application.UnitTests.Identity
{
    public class IdentityServiceTests
    {
        private readonly Mock<UserManager<ApplicationUser>> _userManagerMock;
        private readonly Mock<IEmailService> _emailServiceMock;
        private readonly Mock<IFileStorageService> _fileStorageServiceMock;
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<IOptions<EmailSettings>> _emailSettingsMock;
        private readonly Mock<IOptions<JwtSettings>> _jwtSettingsMock;
        private readonly Mock<ILogger<IdentityService>> _loggerMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly List<Mock<IExternalAuthValidator>> _externalAuthValidatorsMocks;
        private readonly IdentityService _sut; 

        public IdentityServiceTests()
        {
            var userStoreMock = new Mock<IUserStore<ApplicationUser>>();
            _userManagerMock = new Mock<UserManager<ApplicationUser>>(userStoreMock.Object, null!, null!, null!, null!, null!, null!, null!, null!);
            
            _emailServiceMock = new Mock<IEmailService>();
            _fileStorageServiceMock = new Mock<IFileStorageService>();
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            
            _emailSettingsMock = new Mock<IOptions<EmailSettings>>();
            _emailSettingsMock.Setup(e => e.Value).Returns(new EmailSettings { ConfirmationTokenExpirationHours = 24 });
            
            _jwtSettingsMock = new Mock<IOptions<JwtSettings>>();
            _jwtSettingsMock.Setup(j => j.Value).Returns(new JwtSettings 
            { 
                SecretKey = "a_very_long_secret_key_that_is_at_least_32_bytes_long", 
                Issuer = "Test", 
                Audience = "Test", 
                AccessTokenExpirationMinutes = 60,
                RefreshTokenExpirationDays = 7
            });
            
            _loggerMock = new Mock<ILogger<IdentityService>>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _externalAuthValidatorsMocks = new List<Mock<IExternalAuthValidator>>();

            _sut = new IdentityService(
                _userManagerMock.Object,
                _emailServiceMock.Object,
                _fileStorageServiceMock.Object,
                _unitOfWorkMock.Object,
                _emailSettingsMock.Object,
                _jwtSettingsMock.Object,
                _loggerMock.Object,
                _auditLoggerMock.Object,
                _externalAuthValidatorsMocks.Select(m => m.Object)
            );
        }

        #region RegisterUserAsync Tests

        [Fact]
        public async Task RegisterUserAsync_WhenPhoneNumberAlreadyExists_ThrowsConflictException()
        {
            var request = new RegisterUserRequest { Username = "testuser", PhoneNumber = "1234567890", Password = "Password123!" };
            var existingUser = new ApplicationUser { PhoneNumber = "1234567890" };
            
            var usersQueryable = new List<ApplicationUser> { existingUser }.AsQueryable().BuildMock();
            _userManagerMock.Setup(u => u.Users).Returns(usersQueryable);

            Func<Task> act = async () => await _sut.RegisterUserAsync(request);

            await act.Should().ThrowAsync<ConflictException>().WithMessage("*phone number*");
        }

        [Fact]
        public async Task RegisterUserAsync_WhenIdentityCreationFails_ThrowsValidationException()
        {
            var request = new RegisterUserRequest { Username = "testuser", Password = "WeakPassword" };
            
            var usersQueryable = new List<ApplicationUser>().AsQueryable().BuildMock();
            _userManagerMock.Setup(u => u.Users).Returns(usersQueryable);

            _userManagerMock.Setup(u => u.CreateAsync(It.IsAny<ApplicationUser>(), It.IsAny<string>()))
                .ReturnsAsync(IdentityResult.Failed(new IdentityError { Description = "Password is too weak" }));

            Func<Task> act = async () => await _sut.RegisterUserAsync(request);

            await act.Should().ThrowAsync<ValidationException>();
        }

        [Fact]
        public async Task RegisterUserAsync_WithValidDetails_CreatesUserAndSendsEmail()
        {
            var request = new RegisterUserRequest 
            { 
                Username = "testuser", 
                Email = "test@example.com", 
                FirstName = "Test", 
                LastName = "User", 
                Password = "Password123!" 
            };
            
            var usersQueryable = new List<ApplicationUser>().AsQueryable().BuildMock();
            _userManagerMock.Setup(u => u.Users).Returns(usersQueryable);

            _userManagerMock.Setup(u => u.CreateAsync(It.IsAny<ApplicationUser>(), It.IsAny<string>()))
                .ReturnsAsync(IdentityResult.Success);

            _userManagerMock.Setup(u => u.AddToRoleAsync(It.IsAny<ApplicationUser>(), It.IsAny<string>()))
                .ReturnsAsync(IdentityResult.Success);
                
            _userManagerMock.Setup(u => u.GenerateEmailConfirmationTokenAsync(It.IsAny<ApplicationUser>()))
                .ReturnsAsync("fake-token");
                
            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);

            var result = await _sut.RegisterUserAsync(request);

            result.Should().NotBeNull();
            result.Username.Should().Be("testuser");
            
            _userManagerMock.Verify(u => u.CreateAsync(It.IsAny<ApplicationUser>(), request.Password), Times.Once);
            tokenRepoMock.Verify(r => r.AddAsync(It.IsAny<EmailVerificationToken>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _emailServiceMock.Verify(e => e.SendTemplatedEmailAsync(It.IsAny<TemplatedEmailMessage>(), It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region LoginAsync Tests

        [Fact]
        public async Task LoginAsync_WhenUsernameDoesNotExist_ThrowsUnauthorizedException()
        {
            var request = new LoginRequest { Username = "nonexistent", Password = "Password123!" };
            _userManagerMock.Setup(u => u.FindByNameAsync(request.Username)).ReturnsAsync((ApplicationUser)null);

            Func<Task> act = async () => await _sut.LoginAsync(request, "127.0.0.1", "TestAgent");

            await act.Should().ThrowAsync<UnauthorizedException>();
            _auditLoggerMock.Verify(a => a.RecordAuditLogAsync(It.IsAny<Guid>(), It.IsAny<string>(), AuditAction.LoginFailed, It.IsAny<AuditEntityType>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task LoginAsync_WhenPasswordIsIncorrect_ThrowsUnauthorizedExceptionAndIncrementsFailedCount()
        {
            var request = new LoginRequest { Username = "testuser", Password = "WrongPassword" };
            var user = new ApplicationUser { Id = Guid.NewGuid(), UserName = "testuser", EmailConfirmed = true };
            
            _userManagerMock.Setup(u => u.FindByNameAsync(request.Username)).ReturnsAsync(user);
            _userManagerMock.Setup(u => u.CheckPasswordAsync(user, request.Password)).ReturnsAsync(false);

            Func<Task> act = async () => await _sut.LoginAsync(request, "127.0.0.1", "TestAgent");

            await act.Should().ThrowAsync<UnauthorizedException>();
            _userManagerMock.Verify(u => u.AccessFailedAsync(user), Times.Once);
        }

        [Fact]
        public async Task LoginAsync_WhenCredentialsAreValid_ReturnsTokensAndCreatesSession()
        {
            var request = new LoginRequest { Username = "testuser", Password = "Password123!" };
            var user = new ApplicationUser 
            { 
                Id = Guid.NewGuid(), 
                UserName = "testuser",
                Email = "test@example.com",
                FirstName = "Test",
                LastName = "User",
                EmailConfirmed = true 
            };
            
            _userManagerMock.Setup(u => u.FindByNameAsync(request.Username)).ReturnsAsync(user);
            _userManagerMock.Setup(u => u.CheckPasswordAsync(user, request.Password)).ReturnsAsync(true);
            _userManagerMock.Setup(u => u.GetRolesAsync(user)).ReturnsAsync(new List<string> { "User" });
            
            var sessionRepoMock = new Mock<IGenericRepository<UserSession, Guid>>();
            _unitOfWorkMock.Setup(u => u.Repository<UserSession, Guid>()).Returns(sessionRepoMock.Object);

            var result = await _sut.LoginAsync(request, "127.0.0.1", "TestAgent");

            result.Should().NotBeNull();
            result.AccessToken.Should().NotBeNullOrEmpty();
            result.RefreshToken.Should().NotBeNullOrEmpty();
            
            _userManagerMock.Verify(u => u.ResetAccessFailedCountAsync(user), Times.Once);
            sessionRepoMock.Verify(s => s.AddAsync(It.IsAny<UserSession>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region ConfirmEmailAsync Tests

        [Fact]
        public async Task ConfirmEmailAsync_WhenCodeFormatIsInvalid_ThrowsBadRequestException()
        {
            var request = new ConfirmEmailRequest { Code = "invalid-guid" };

            Func<Task> act = async () => await _sut.ConfirmEmailAsync(request);

            await act.Should().ThrowAsync<BadRequestException>().WithMessage("*format*");
        }

        [Fact]
        public async Task ConfirmEmailAsync_WhenTokenIsInvalidOrExpired_ThrowsBadRequestException()
        {
            var request = new ConfirmEmailRequest { Code = Guid.NewGuid().ToString() };
            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            tokenRepoMock.Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<EmailVerificationToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((EmailVerificationToken)null);
                
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);

            Func<Task> act = async () => await _sut.ConfirmEmailAsync(request);

            await act.Should().ThrowAsync<BadRequestException>().WithMessage("*expired*");
        }

        [Fact]
        public async Task ConfirmEmailAsync_WhenUserEmailIsAlreadyConfirmed_ReturnsSuccessMessage()
        {
            var request = new ConfirmEmailRequest { Code = Guid.NewGuid().ToString() };
            var token = new EmailVerificationToken { UserId = Guid.NewGuid().ToString(), Token = "valid-token" };
            var user = new ApplicationUser { Id = Guid.Parse(token.UserId), EmailConfirmed = true, Email = "test@test.com" };

            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            tokenRepoMock.Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<EmailVerificationToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(token);
                
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);
            _userManagerMock.Setup(u => u.FindByIdAsync(token.UserId)).ReturnsAsync(user);

            var result = await _sut.ConfirmEmailAsync(request);

            result.IsConfirmed.Should().BeTrue();
            result.Message.Should().Contain("already confirmed");
        }

        [Fact]
        public async Task ConfirmEmailAsync_WhenValidRequest_ConfirmsEmailAndUpdatesToken()
        {
            var request = new ConfirmEmailRequest { Code = Guid.NewGuid().ToString() };
            var token = new EmailVerificationToken { UserId = Guid.NewGuid().ToString(), Token = "valid-token" };
            var user = new ApplicationUser { Id = Guid.Parse(token.UserId), EmailConfirmed = false, Email = "test@test.com" };

            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            tokenRepoMock.Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<EmailVerificationToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(token);
                
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);
            _userManagerMock.Setup(u => u.FindByIdAsync(token.UserId)).ReturnsAsync(user);
            _userManagerMock.Setup(u => u.ConfirmEmailAsync(user, token.Token)).ReturnsAsync(IdentityResult.Success);

            var result = await _sut.ConfirmEmailAsync(request);

            tokenRepoMock.Verify(r => r.Update(token), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            token.IsUsed.Should().BeTrue();
        }

        #endregion

        #region ForgotPasswordAsync Tests

        [Fact]
        public async Task ForgotPasswordAsync_WhenUserNotFound_ReturnsSuccessMessageWithoutSendingEmail()
        {
            var request = new ForgotPasswordRequest { Email = "nonexistent@test.com" };
            _userManagerMock.Setup(u => u.FindByEmailAsync(request.Email)).ReturnsAsync((ApplicationUser)null);

            var result = await _sut.ForgotPasswordAsync(request);

            result.Message.Should().Contain("reset link has been sent");
            _userManagerMock.Verify(u => u.GeneratePasswordResetTokenAsync(It.IsAny<ApplicationUser>()), Times.Never);
        }

        [Fact]
        public async Task ForgotPasswordAsync_WhenValidUser_GeneratesTokenAndSendsEmail()
        {
            var request = new ForgotPasswordRequest { Email = "test@test.com" };
            var user = new ApplicationUser { Id = Guid.NewGuid(), Email = "test@test.com" };
            
            _userManagerMock.Setup(u => u.FindByEmailAsync(request.Email)).ReturnsAsync(user);
            _userManagerMock.Setup(u => u.HasPasswordAsync(user)).ReturnsAsync(true);
            _userManagerMock.Setup(u => u.GeneratePasswordResetTokenAsync(user)).ReturnsAsync("reset-token");

            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);

            var result = await _sut.ForgotPasswordAsync(request);

            result.Message.Should().Contain("reset link has been sent");
            tokenRepoMock.Verify(r => r.AddAsync(It.IsAny<EmailVerificationToken>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _emailServiceMock.Verify(e => e.SendTemplatedEmailAsync(It.IsAny<TemplatedEmailMessage>(), It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region ResetPasswordAsync Tests

        [Fact]
        public async Task ResetPasswordAsync_WhenTokenIsInvalidOrExpired_ThrowsBadRequestException()
        {
            var request = new ResetPasswordRequest { Code = Guid.NewGuid().ToString(), NewPassword = "NewPassword123!" };
            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            tokenRepoMock.Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<EmailVerificationToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((EmailVerificationToken)null);
                
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);

            Func<Task> act = async () => await _sut.ResetPasswordAsync(request);

            await act.Should().ThrowAsync<BadRequestException>().WithMessage("*expired*");
        }

        [Fact]
        public async Task ResetPasswordAsync_WhenValidRequest_ResetsPasswordAndUpdatesToken()
        {
            var request = new ResetPasswordRequest { Code = Guid.NewGuid().ToString(), NewPassword = "NewPassword123!" };
            var token = new EmailVerificationToken { UserId = Guid.NewGuid().ToString(), Token = "valid-token" };
            var user = new ApplicationUser { Id = Guid.Parse(token.UserId) };

            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            tokenRepoMock.Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<EmailVerificationToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(token);
                
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);
            _userManagerMock.Setup(u => u.FindByIdAsync(token.UserId)).ReturnsAsync(user);
            _userManagerMock.Setup(u => u.ResetPasswordAsync(user, token.Token, request.NewPassword)).ReturnsAsync(IdentityResult.Success);

            var result = await _sut.ResetPasswordAsync(request);

            tokenRepoMock.Verify(r => r.Update(token), Times.Once);
            _userManagerMock.Verify(u => u.UpdateAsync(user), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            token.IsUsed.Should().BeTrue();
            result.Message.Should().Contain("successfully");
        }

        #endregion

        #region ResendConfirmationEmailAsync & 6-Digit OTP Tests

        [Fact]
        public async Task ResendConfirmationEmailAsync_WhenWithinCooldown_ThrowsTooManyRequestsException()
        {
            var user = new ApplicationUser { Id = Guid.NewGuid(), Email = "stuck@test.com", EmailConfirmed = false };
            _userManagerMock.Setup(u => u.FindByEmailAsync("stuck@test.com")).ReturnsAsync(user);

            var recentToken = new EmailVerificationToken
            {
                UserId = user.Id.ToString(),
                Purpose = EmailVerificationPurpose.EmailConfirmation,
                CreatedOn = DateTime.UtcNow.AddSeconds(-15),
                ExpiresAt = DateTime.UtcNow.AddHours(1)
            };

            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            tokenRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<EmailVerificationToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<EmailVerificationToken> { recentToken });
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);

            Func<Task> act = async () => await _sut.ResendConfirmationEmailAsync(new ResendConfirmationEmailRequest { Email = "stuck@test.com" });

            await act.Should().ThrowAsync<TooManyRequestsException>();
        }

        [Fact]
        public async Task ResendConfirmationEmailAsync_WhenCooldownElapsed_InvalidatesPriorTokenAndSendsNewOtp()
        {
            var user = new ApplicationUser { Id = Guid.NewGuid(), Email = "retry@test.com", FirstName = "Jane", LastName = "Doe", EmailConfirmed = false };
            _userManagerMock.Setup(u => u.FindByEmailAsync("retry@test.com")).ReturnsAsync(user);
            _userManagerMock.Setup(u => u.GenerateEmailConfirmationTokenAsync(user)).ReturnsAsync("identity-token");

            var priorToken = new EmailVerificationToken
            {
                UserId = user.Id.ToString(),
                Purpose = EmailVerificationPurpose.EmailConfirmation,
                CreatedOn = DateTime.UtcNow.AddMinutes(-5),
                ExpiresAt = DateTime.UtcNow.AddHours(1),
                IsUsed = false
            };

            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            tokenRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<EmailVerificationToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<EmailVerificationToken> { priorToken });
            tokenRepoMock.Setup(r => r.GetByIdForUpdateAsync(priorToken.Id, It.IsAny<CancellationToken>()))
                .ReturnsAsync(priorToken);
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);

            TemplatedEmailMessage? capturedEmail = null;
            _emailServiceMock
                .Setup(e => e.SendTemplatedEmailAsync(It.IsAny<TemplatedEmailMessage>(), It.IsAny<CancellationToken>()))
                .Callback<TemplatedEmailMessage, CancellationToken>((m, _) => capturedEmail = m)
                .ReturnsAsync(new EmailResult { Success = true });

            var result = await _sut.ResendConfirmationEmailAsync(new ResendConfirmationEmailRequest { UsernameOrEmail = "retry@test.com" });

            priorToken.IsUsed.Should().BeTrue();
            result.CooldownSeconds.Should().Be(60);
            capturedEmail.Should().NotBeNull();
            capturedEmail!.TemplateData.Should().ContainKey("Otp");
            capturedEmail.TemplateData["Otp"].ToString().Should().MatchRegex(@"^\d{6}$");
        }

        [Fact]
        public async Task ConfirmEmailAsync_WithValidSixDigitOtp_ConfirmsEmail()
        {
            var user = new ApplicationUser { Id = Guid.NewGuid(), Email = "otp@test.com", FirstName = "A", LastName = "B", EmailConfirmed = false };
            _userManagerMock.Setup(u => u.FindByEmailAsync("otp@test.com")).ReturnsAsync(user);
            _userManagerMock.Setup(u => u.GenerateEmailConfirmationTokenAsync(user)).ReturnsAsync("identity-confirm-token");
            _userManagerMock.Setup(u => u.ConfirmEmailAsync(user, "identity-confirm-token")).ReturnsAsync(IdentityResult.Success);

            EmailVerificationToken? savedToken = null;
            string? emittedOtp = null;

            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            tokenRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<EmailVerificationToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(() => savedToken is null ? new List<EmailVerificationToken>() : new List<EmailVerificationToken> { savedToken });
            tokenRepoMock.Setup(r => r.AddAsync(It.IsAny<EmailVerificationToken>(), It.IsAny<CancellationToken>()))
                .Callback<EmailVerificationToken, CancellationToken>((t, _) => { t.CreatedOn = DateTime.UtcNow; savedToken = t; })
                .ReturnsAsync((EmailVerificationToken t, CancellationToken _) => t);
            tokenRepoMock.Setup(r => r.GetByIdForUpdateAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(() => savedToken);
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);

            _emailServiceMock
                .Setup(e => e.SendTemplatedEmailAsync(It.IsAny<TemplatedEmailMessage>(), It.IsAny<CancellationToken>()))
                .Callback<TemplatedEmailMessage, CancellationToken>((m, _) => emittedOtp = m.TemplateData["Otp"].ToString())
                .ReturnsAsync(new EmailResult { Success = true });

            await _sut.ResendConfirmationEmailAsync(new ResendConfirmationEmailRequest { Email = "otp@test.com" });

            savedToken.Should().NotBeNull();
            savedToken!.OtpHash.Should().NotBeNullOrEmpty();
            savedToken.OtpHash.Should().NotBe(emittedOtp); // Must be hashed at rest

            var confirmResult = await _sut.ConfirmEmailAsync(new ConfirmEmailRequest
            {
                Email = "otp@test.com",
                Code = emittedOtp!
            });

            confirmResult.IsConfirmed.Should().BeTrue();
            savedToken.IsUsed.Should().BeTrue();
        }

        [Fact]
        public async Task ConfirmEmailAsync_WithWrongOtpFiveTimes_LocksOutToken()
        {
            var user = new ApplicationUser { Id = Guid.NewGuid(), Email = "brute@test.com", EmailConfirmed = false };
            _userManagerMock.Setup(u => u.FindByEmailAsync("brute@test.com")).ReturnsAsync(user);

            var token = new EmailVerificationToken
            {
                UserId = user.Id.ToString(),
                Purpose = EmailVerificationPurpose.EmailConfirmation,
                Token = "identity-token",
                OtpHash = "deadbeef",
                OtpExpiresAt = DateTime.UtcNow.AddMinutes(15),
                ExpiresAt = DateTime.UtcNow.AddHours(1),
                CreatedOn = DateTime.UtcNow,
                FailedAttempts = 4,
                IsUsed = false
            };

            var tokenRepoMock = new Mock<IGenericRepository<EmailVerificationToken, Guid>>();
            tokenRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<EmailVerificationToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<EmailVerificationToken> { token });
            tokenRepoMock.Setup(r => r.GetByIdForUpdateAsync(token.Id, It.IsAny<CancellationToken>()))
                .ReturnsAsync(token);
            _unitOfWorkMock.Setup(u => u.Repository<EmailVerificationToken, Guid>()).Returns(tokenRepoMock.Object);

            Func<Task> act = async () => await _sut.ConfirmEmailAsync(new ConfirmEmailRequest
            {
                Email = "brute@test.com",
                Code = "000000"
            });

            await act.Should().ThrowAsync<BadRequestException>().WithMessage("*Maximum verification attempts*");
            token.FailedAttempts.Should().Be(5);
            token.IsUsed.Should().BeTrue();
        }

        #endregion
    }
}

using FluentValidation;
using Greyboard.Application.Abstractions.Classwork.DTOs;

namespace Greyboard.Application.Classwork.Validators;

public class ScanQRCodeRequestValidator : AbstractValidator<ScanQRCodeRequest>
{
    public ScanQRCodeRequestValidator()
    {
        RuleFor(x => x.Code)
            .NotEmpty().WithMessage("QR code is required.")
            .MaximumLength(64).WithMessage("QR code must not exceed 64 characters.");
    }
}

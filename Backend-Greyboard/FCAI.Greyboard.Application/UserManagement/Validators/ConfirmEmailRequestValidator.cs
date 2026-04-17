using FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;
using FluentValidation;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace FCAI.Greyboard.Application.UserManagement.Validators
{
    public class ConfirmEmailRequestValidator : AbstractValidator<ConfirmEmailRequest>
    {
        public ConfirmEmailRequestValidator()
        {
            RuleFor(x => x.Code)
                .NotEmpty().WithMessage("Confirmation code is required.")
                .Must(code => Guid.TryParse(code, out _))
                .WithMessage("Invalid confirmation code format.");
        }
    }
}

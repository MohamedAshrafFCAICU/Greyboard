using FluentValidation;
using Greyboard.Application.Abstractions.Classwork.DTOs;

namespace Greyboard.Application.Classwork.Validators;

public class AddStudentAttendanceRequestValidator : AbstractValidator<AddStudentAttendanceRequest>
{
    public AddStudentAttendanceRequestValidator()
    {
        RuleFor(x => x.StudentIdInCourse)
            .NotEmpty().WithMessage("Student ID in course is required.");
    }
}

import { Component, inject, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute } from '@angular/router';
import { CourseApiService } from '../../api/course-api.service';
import { CourseStateService } from '../../services/course-state.service';
import { CourseEnrollmentItemResponse, WaitingListItemResponse, CourseInfo } from '../../models/course.model';

@Component({
  selector: 'app-people',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './people.component.html',
  styleUrl: './people.component.css'
})
export class PeopleComponent implements OnInit {
  private readonly route = inject(ActivatedRoute);
  private readonly courseApi = inject(CourseApiService);
  private readonly courseState = inject(CourseStateService);

  courseId: string = '';
  course: CourseInfo | null = null;
  
  instructors: CourseEnrollmentItemResponse[] = [];
  students: CourseEnrollmentItemResponse[] = [];
  waitlist: WaitingListItemResponse[] = [];
  
  // Counts from backend
  studentsCount: number = 0;
  instructorsCount: number = 0;
  waitlistCount: number = 0;
  
  instructorsExpanded = true;
  waitlistExpanded = true;
  studentsExpanded = true;
  
  isLoading = false;
  error: string | null = null;

  // Confirmation dialog
  showConfirmDialog = false;
  confirmDialogTitle = '';
  confirmDialogMessage = '';
  memberToRemove: CourseEnrollmentItemResponse | null = null;
  
  // Assign instructor dialog
  showAssignDialog = false;
  studentToPromote: CourseEnrollmentItemResponse | null = null;

  ngOnInit(): void {
    this.courseId = this.route.parent?.snapshot.paramMap.get('id') || '';
    
    this.courseState.course$.subscribe(course => {
      this.course = course;
      // Load waitlist after course is loaded
      if (this.course && this.courseId) {
        this.loadWaitlist();
      }
    });
    
    if (this.courseId) {
      this.loadEnrollments();
    }
  }

  loadEnrollments(): void {
    this.isLoading = true;
    this.courseApi.getCourseEnrollments(this.courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          // Use backend-provided student count
          this.studentsCount = response.data.numberOfStudents;
          
          // Filter enrollments by role
          this.instructors = response.data.enrollments.filter(e => e.role === 'Instructor');
          this.students = response.data.enrollments.filter(e => e.role === 'Student');
          
          // Compute instructor count from filtered array
          this.instructorsCount = this.instructors.length;
        }
        this.isLoading = false;
      },
      error: () => {
        this.error = 'Failed to load enrollments';
        this.isLoading = false;
      }
    });
  }

  loadWaitlist(): void {
    // Always try to load waitlist, let the backend handle the validation
    this.courseApi.getWaitingList(this.courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.waitlist = response.data.pendingRequests;
          this.waitlistCount = this.waitlist.length;
        }
      },
      error: () => {
        // Waitlist might not be enabled, ignore error
        console.log('Waitlist not available or not enabled');
      }
    });
  }

  getInitials(firstName: string, lastName: string): string {
    return `${firstName.charAt(0)}${lastName.charAt(0)}`.toUpperCase();
  }

  acceptEnrollment(userId: string): void {
    this.courseApi.respondToEnrollment(this.courseId, {
      enrollmentUserId: userId,
      response: 1
    }).subscribe({
      next: () => {
        this.loadEnrollments();
        this.loadWaitlist();
      },
      error: (err) => {
        alert('Failed to accept enrollment');
      }
    });
  }

  rejectEnrollment(userId: string): void {
    this.courseApi.respondToEnrollment(this.courseId, {
      enrollmentUserId: userId,
      response: 0
    }).subscribe({
      next: () => {
        this.loadWaitlist();
      },
      error: (err) => {
        alert('Failed to reject enrollment');
      }
    });
  }

  assignInstructor(userId: string): void {
    if (confirm('Are you sure you want to promote this student to instructor?')) {
      this.courseApi.manageEnrollment(this.courseId, {
        enrollmentUserId: userId,
        action: 1
      }).subscribe({
        next: () => {
          this.loadEnrollments();
        },
        error: (err) => {
          alert('Failed to assign instructor role');
        }
      });
    }
  }

  confirmAssignInstructor(student: CourseEnrollmentItemResponse): void {
    this.studentToPromote = student;
    this.showAssignDialog = true;
  }

  executeAssignInstructor(): void {
    if (!this.studentToPromote) return;

    this.courseApi.manageEnrollment(this.courseId, {
      enrollmentUserId: this.studentToPromote.userId,
      action: 1
    }).subscribe({
      next: () => {
        this.loadEnrollments();
        this.closeAssignDialog();
      },
      error: (err) => {
        alert('Failed to assign instructor role');
        this.closeAssignDialog();
      }
    });
  }

  closeAssignDialog(): void {
    this.showAssignDialog = false;
    this.studentToPromote = null;
  }

  confirmRemoveMember(member: CourseEnrollmentItemResponse): void {
    this.memberToRemove = member;
    
    if (member.role === 'Instructor') {
      this.confirmDialogTitle = 'Remove Instructor';
      this.confirmDialogMessage = 'Are you sure you want to remove this instructor from the course?';
    } else {
      this.confirmDialogTitle = 'Remove Student';
      this.confirmDialogMessage = 'Are you sure you want to remove this student from the course?';
    }
    
    this.showConfirmDialog = true;
  }

  executeRemoveMember(): void {
    if (!this.memberToRemove) return;

    this.courseApi.manageEnrollment(this.courseId, {
      enrollmentUserId: this.memberToRemove.userId,
      action: 0
    }).subscribe({
      next: () => {
        this.loadEnrollments();
        this.closeConfirmDialog();
      },
      error: (err) => {
        alert(`Failed to remove ${this.memberToRemove?.role.toLowerCase()}`);
        this.closeConfirmDialog();
      }
    });
  }

  closeConfirmDialog(): void {
    this.showConfirmDialog = false;
    this.confirmDialogTitle = '';
    this.confirmDialogMessage = '';
    this.memberToRemove = null;
  }

  removeMember(userId: string, role: string): void {
    if (confirm(`Are you sure you want to remove this ${role.toLowerCase()}?`)) {
      this.courseApi.manageEnrollment(this.courseId, {
        enrollmentUserId: userId,
        action: 0
      }).subscribe({
        next: () => {
          this.loadEnrollments();
        },
        error: (err) => {
          alert('Failed to remove member');
        }
      });
    }
  }

  isCreator(): boolean {
    return this.course?.userRole === 'Creator';
  }

  isCreatorOrInstructor(): boolean {
    return this.course?.userRole === 'Creator' || this.course?.userRole === 'Instructor';
  }
}

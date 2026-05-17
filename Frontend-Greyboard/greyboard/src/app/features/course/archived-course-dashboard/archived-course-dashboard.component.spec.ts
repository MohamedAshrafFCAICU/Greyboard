import { ComponentFixture, TestBed } from '@angular/core/testing';

import { ArchivedCourseDashboardComponent } from './archived-course-dashboard.component';

describe('ArchivedCourseDashboardComponent', () => {
  let component: ArchivedCourseDashboardComponent;
  let fixture: ComponentFixture<ArchivedCourseDashboardComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [ArchivedCourseDashboardComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(ArchivedCourseDashboardComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});

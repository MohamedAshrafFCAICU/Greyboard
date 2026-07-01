import { ComponentFixture, TestBed } from '@angular/core/testing';

import { CourseOversightComponent } from './course-oversight.component';

describe('CourseOversightComponent', () => {
  let component: CourseOversightComponent;
  let fixture: ComponentFixture<CourseOversightComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [CourseOversightComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(CourseOversightComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});

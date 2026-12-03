import { ComponentFixture, TestBed } from '@angular/core/testing';

import { SystemAnnouncementComponent } from './system-announcement.component';

describe('SystemAnnouncementComponent', () => {
  let component: SystemAnnouncementComponent;
  let fixture: ComponentFixture<SystemAnnouncementComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SystemAnnouncementComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(SystemAnnouncementComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});

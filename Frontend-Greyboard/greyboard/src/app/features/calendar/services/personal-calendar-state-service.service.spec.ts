import { TestBed } from '@angular/core/testing';

import { PersonalCalendarStateServiceService } from './personal-calendar-state-service.service';

describe('PersonalCalendarStateServiceService', () => {
  let service: PersonalCalendarStateServiceService;

  beforeEach(() => {
    TestBed.configureTestingModule({});
    service = TestBed.inject(PersonalCalendarStateServiceService);
  });

  it('should be created', () => {
    expect(service).toBeTruthy();
  });
});

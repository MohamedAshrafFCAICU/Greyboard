import { TestBed } from '@angular/core/testing';

import { PersonalCalendarStateService } from './personal-calendar-state.service';

describe('PersonalCalendarStateService', () => {
  let service: PersonalCalendarStateService;

  beforeEach(() => {
    TestBed.configureTestingModule({});
    service = TestBed.inject(PersonalCalendarStateService);
  });

  it('should be created', () => {
    expect(service).toBeTruthy();
  });
});

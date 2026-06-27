import { TestBed } from '@angular/core/testing';

import { PersonalCalendarApiService } from './personal-calendar-api.service';

describe('PersonalCalendarApiService', () => {
  let service: PersonalCalendarApiService;

  beforeEach(() => {
    TestBed.configureTestingModule({});
    service = TestBed.inject(PersonalCalendarApiService);
  });

  it('should be created', () => {
    expect(service).toBeTruthy();
  });
});

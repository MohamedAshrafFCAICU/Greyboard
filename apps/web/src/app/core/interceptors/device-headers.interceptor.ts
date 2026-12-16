import { inject } from '@angular/core';
import { HttpInterceptorFn } from '@angular/common/http';
import { environment } from '../../../environments/environment';
import { DeviceIdentityService } from '../services/device-identity.service';

export const deviceHeadersInterceptor: HttpInterceptorFn = (request, next) => {
  const isApiRequest =
    request.url.startsWith(environment.apiUrl) ||
    request.url.startsWith('/api');

  if (!isApiRequest) {
    return next(request);
  }

  const deviceIdentity = inject(DeviceIdentityService);
  const headersToSet: Record<string, string> = {};

  if (!request.headers.has('X-Greyboard-Device-Id')) {
    headersToSet['X-Greyboard-Device-Id'] = deviceIdentity.getDeviceId();
  }
  if (!request.headers.has('X-Greyboard-Device-Name')) {
    headersToSet['X-Greyboard-Device-Name'] = deviceIdentity.getDeviceName();
  }
  if (!request.headers.has('X-Greyboard-Client')) {
    headersToSet['X-Greyboard-Client'] = deviceIdentity.getClientPlatform();
  }

  if (Object.keys(headersToSet).length === 0) {
    return next(request);
  }

  return next(request.clone({ setHeaders: headersToSet }));
};

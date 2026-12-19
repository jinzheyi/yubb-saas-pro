import { defHttp } from '@/config/axios/defHttpCompat';

const api = {
  overview: '/bpm/launch-favorite/overview',
  toggle: '/bpm/launch-favorite/toggle',
  recordRecent: '/bpm/launch-favorite/record-recent',
};

export function getLaunchOverviewApi() {
  return defHttp.get({ url: api.overview });
}

export function toggleLaunchFavoriteApi(processId: number | string) {
  return defHttp.post({ url: api.toggle, params: { processId } });
}

export function recordLaunchRecentApi(processId: number | string) {
  return defHttp.post({ url: api.recordRecent, params: { processId } });
}

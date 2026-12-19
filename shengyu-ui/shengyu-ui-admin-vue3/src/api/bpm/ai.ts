import { defHttp } from '@/config/axios/defHttpCompat';

export function reviewSummaryApi(data: { instanceId: number; taskId?: number; customPrompt?: string }) {
  return defHttp.post({ url: '/bpm/ai/review-summary', data });
}

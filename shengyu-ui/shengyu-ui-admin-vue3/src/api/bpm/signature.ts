import request from '@/config/axios';

export interface BpmUserSignatureVO {
  id?: number;
  name: string;
  signType?: number;
  imageUrl: string;
  isDefault?: boolean;
  status?: number;
  updateTime?: string;
}

export interface BpmUserContextVO {
  userId?: number;
  nickname?: string;
  username?: string;
  mobile?: string;
  avatar?: string;
  deptId?: number;
  deptName?: string;
  postName?: string;
}

let cachedUserContext: BpmUserContextVO | null = null;
let pendingContextPromise: Promise<BpmUserContextVO> | null = null;

export const clearUserContextCache = () => {
  cachedUserContext = null;
  pendingContextPromise = null;
};

export const getMySignaturesApi = (): Promise<BpmUserSignatureVO[]> => {
  return request.get({ url: '/bpm/signature/my-list' });
};

export const getMyDefaultSignatureApi = (): Promise<BpmUserSignatureVO | null> => {
  return request.get({ url: '/bpm/signature/my-default' });
};

export const saveMySignatureApi = (data: BpmUserSignatureVO): Promise<number> => {
  return request.post({ url: '/bpm/signature/save', data });
};

export const deleteMySignatureApi = (id: number): Promise<boolean> => {
  return request.delete({ url: '/bpm/signature/delete', params: { id } });
};

export const setDefaultSignatureApi = (id: number): Promise<boolean> => {
  return request.post({ url: '/bpm/signature/set-default', params: { id } });
};

export const getBpmUserContextApi = async (forceRefresh = false): Promise<BpmUserContextVO> => {
  if (!forceRefresh && cachedUserContext) {
    return cachedUserContext;
  }
  if (!forceRefresh && pendingContextPromise) {
    return pendingContextPromise;
  }
  pendingContextPromise = request
    .get<BpmUserContextVO>({ url: '/bpm/signature/user-context' })
    .then((res) => {
      cachedUserContext = res || {};
      return cachedUserContext;
    })
    .finally(() => {
      pendingContextPromise = null;
    });
  return pendingContextPromise;
};

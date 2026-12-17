/*
 * @Description: 流程转办配置
 * @Author: 
 * @Date: 2026-07-10
 */
import { defHttp } from '@/config/axios/defHttpCompat';

enum Api {
  list = '/bpm/transfer-configure/page',
  get = '/bpm/transfer-configure/get',
  create = '/bpm/transfer-configure/create',
  update = '/bpm/transfer-configure/update',
  delete = '/bpm/transfer-configure/delete',
  toggleEnable = '/bpm/transfer-configure/toggle-enable',
  my = '/bpm/transfer-configure/my',
  saveMy = '/bpm/transfer-configure/save',
}

/**
 * 分页列表接口
 * @param data
 */
export const list = (data) =>
  defHttp.post({ url: Api.list, data });

/**
 * 查询详情接口
 * @param params
 */
export const get = (params) =>
  defHttp.get({ url: Api.get, params });

/**
 * 新增接口
 * @param data
 */
export const create = (data) =>
  defHttp.post({ url: Api.create, data });

/**
 * 编辑接口
 * @param data
 */
export const update = (data) =>
  defHttp.post({ url: Api.update, data });

/**
 * 删除接口
 * @param ids
 */
export const deleteByIds = (ids: number[]) =>
  defHttp.post({ url: Api.delete, data: ids });

/**
 * 启用/禁用接口
 * @param id
 */
export const toggleEnable = (id: number, enable: number) =>
  defHttp.post({ url: Api.toggleEnable, params: { id, enable } }, { joinParamsToUrl: true, errorMessageMode: 'message' });

export const getMyTransfer = () =>
  defHttp.get({ url: Api.my });

export const saveMyTransfer = (data) =>
  defHttp.post({ url: Api.saveMy, data });

import request from '@/config/axios'

export interface TenantDataSourceVO {
  id?: string | number
  tenantId?: string | number
  dsKey: string
  name: string
  dbType: 'MYSQL' | 'POSTGRESQL' | 'DM8'
  jdbcUrl: string
  username: string
  password?: string
  networkMode: 'DIRECT' | 'SSL' | 'SSH_TUNNEL'
  sshHost?: string
  sshPort?: number
  sshUsername?: string
  sshPassword?: string
  sshPrivateKey?: string
  remoteDbHost?: string
  remoteDbPort?: number
  sslTrustStorePath?: string
  sslTrustStorePassword?: string
  maxPoolSize?: number
  minIdle?: number
  connectionTimeoutMs?: number
  socketTimeoutMs?: number
  status?: number
  healthStatus?: string
  lastCheckTime?: string
  lastCheckMessage?: string
  circuitBreakerState?: string
  activeInPool?: boolean
  boundTenantCount?: number
  remark?: string
  createTime?: string
}

export interface TenantDataSourceBindVO {
  tenantId: string | number
  isolationMode: 'SHARED_POOL' | 'CELL_POOL' | 'DEDICATED_DB' | 'REMOTE_DEDICATED'
  primaryDsKey: string
  readonlyDsKeys?: string
  rwSplitEnabled?: boolean
  loadBalanceStrategy?: 'ROUND_ROBIN' | 'RANDOM' | 'LEAST_LATENCY'
  masterStickyMs?: number
  skipTenantLine?: boolean
  readOnly?: boolean
  forceDowngrade?: boolean
  remark?: string
}

export interface TenantDataSourceTestResult {
  success: boolean
  latencyMs: number
  databaseProductName?: string
  databaseProductVersion?: string
  message: string
}

export const getTenantDataSourceList = (params?: {
  tenantId?: string | number
  name?: string
  dbType?: string
  status?: number
}) => {
  return request.get<TenantDataSourceVO[]>({ url: '/platform/tenant-datasource/list', params })
}

export const createTenantDataSource = (data: TenantDataSourceVO) => {
  return request.post<string | number>({ url: '/platform/tenant-datasource/create', data })
}

export const updateTenantDataSource = (data: TenantDataSourceVO) => {
  return request.put<boolean>({ url: '/platform/tenant-datasource/update', data })
}

export const deleteTenantDataSource = (id: string | number) => {
  return request.delete<boolean>({ url: '/platform/tenant-datasource/delete', params: { id } })
}

export const testTenantDataSourceById = (id: string | number) => {
  return request.post<TenantDataSourceTestResult>({ url: '/platform/tenant-datasource/test-by-id', params: { id } })
}

export const testTenantDataSourceConfig = (data: TenantDataSourceVO) => {
  return request.post<TenantDataSourceTestResult>({ url: '/platform/tenant-datasource/test-config', data })
}

export const evictTenantDataSourcePool = (dsKey: string) => {
  return request.post<boolean>({ url: '/platform/tenant-datasource/evict-pool', params: { dsKey } })
}

export interface TenantDataSourceInitRespVO {
  dsKey: string
  tenantId: string | number
  dbType: string
  totalBusinessTables: number
  tablesCreated: number
  tablesExisted: number
  rowsMigrated: number
  verified: boolean
  elapsedMs: number
  message: string
  mismatchedTables?: string[]
}

export const initializeTenantDataSource = (data: {
  dsId: string | number
  tenantId: string | number
  syncTenantData?: boolean
}) => {
  return request.post<TenantDataSourceInitRespVO>({
    url: '/platform/tenant-datasource/initialize',
    data
  })
}

export interface TenantDataSourceMigrateBackRespVO {
  tenantId: string | number
  sourceDsKey: string
  totalBusinessTables: number
  tablesSynced: number
  rowsDeletedFromShared: number
  rowsMigratedBack: number
  verified: boolean
  elapsedMs: number
  message: string
  mismatchedTables?: string[]
}

export interface TenantDataSourcePurgeRespVO {
  tenantId: string | number
  activePrimaryDsKey: string
  tablesScanned: number
  tablesPurged: number
  rowsPurged: number
  elapsedMs: number
  message: string
}

export const migrateBackTenantDataSource = (tenantId: string | number) => {
  return request.post<TenantDataSourceMigrateBackRespVO>({
    url: '/platform/tenant-datasource/migrate-back',
    params: { tenantId }
  })
}

export const purgeTenantSharedData = (tenantId: string | number) => {
  return request.post<TenantDataSourcePurgeRespVO>({
    url: '/platform/tenant-datasource/purge-shared-data',
    params: { tenantId }
  })
}

export const bindTenantDataSource = (data: TenantDataSourceBindVO) => {
  return request.post<boolean>({ url: '/platform/tenant-datasource/bind-tenant', data })
}

export const toggleTenantReadOnly = (tenantId: string | number, readOnly: boolean) => {
  return request.post<boolean>({ url: '/platform/tenant-datasource/toggle-read-only', params: { tenantId, readOnly } })
}

export const getTenantDataSourceBinding = (tenantId: string | number) => {
  return request.get<TenantDataSourceBindVO>({ url: '/platform/tenant-datasource/tenant-binding', params: { tenantId } })
}

export const getTenantDataSourceBindingList = () => {
  return request.get<TenantDataSourceBindVO[]>({ url: '/platform/tenant-datasource/tenant-bindings' })
}

# 生产环境
NODE_ENV=production

VITE_DEV=false

# 请求路径
VITE_BASE_URL='https://apisaas.shengyukj.top'

# 文件上传类型：server - 后端上传， client - 前端直连上传，仅支持 S3 服务
VITE_UPLOAD_TYPE=server

# 接口地址
VITE_API_URL=/platform-api

# 是否删除debugger
VITE_DROP_DEBUGGER=true

# 是否删除console.log
VITE_DROP_CONSOLE=true

# 是否sourcemap
VITE_SOURCEMAP=false

# 打包路径
VITE_BASE_PATH=/

# 输出路径
VITE_OUT_DIR=dist-platform

# 验证码的开关（与后端默认开启保持一致）
VITE_APP_CAPTCHA_ENABLE=true

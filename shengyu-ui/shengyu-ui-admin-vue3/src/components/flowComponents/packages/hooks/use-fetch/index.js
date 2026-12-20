import axios from 'axios'
import { ElMessage } from 'element-plus'
import _ from 'lodash-es'
const instance = axios.create({
	baseURL: import.meta.env.VITE_BASE_URL || '',
	timeout: 20000
})
export const useFetch = (url, config = {}) => {
	return new Promise((resolve, reject) => {
		instance({
			url,
			...config
		})
			.then(({ data: { data, code, msg } }) => {
				switch (code) {
					case 0: // success
						resolve({ code, msg, data })
						break
					case 200: // success
						resolve({ code, data, msg: data?.message ?? msg })
						break
					default:
						// other code
						ElMessage.error(msg)
						reject(new Error(msg))
						break
				}
			})
			.catch(e => {
				if (_.get(e, 'code', '') !== 'ERR_CANCELED') {
					ElMessage.error(e)
				}
				reject(e)
			})
	})
}

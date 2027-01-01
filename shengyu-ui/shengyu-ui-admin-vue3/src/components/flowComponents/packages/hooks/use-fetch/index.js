import _ from 'lodash-es'
import { service } from '@/config/axios/service'

export const useFetch = (url, config = {}) => {
	return new Promise((resolve, reject) => {
		service({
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

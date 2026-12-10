export function convertToChinese(money: number | string) {
  if (money === null || money === undefined || money === '') return ''
  const numStr = typeof money === 'string' ? money : money.toString()
  const parts = numStr.split('.')
  const intPart = parseInt(parts[0]).toString()
  const decPart = parts.length > 1 ? parts[1].padEnd(2, '0').substring(0, 2) : '00'
  const cnNums = ['零', '壹', '贰', '叁', '肆', '伍', '陆', '柒', '捌', '玖']
  const cnIntUnits = ['', '拾', '佰', '仟']
  const cnBigUnits = ['', '万', '亿', '兆']
  const cnDecUnits = ['角', '分']
  let result = ''
  if (parseInt(intPart) > 0) {
    let zeroCount = 0
    const intLen = intPart.length
    for (let i = 0; i < intLen; i++) {
      const n = parseInt(intPart.charAt(i))
      const p = intLen - i - 1
      const q = p / 4
      const m = p % 4
      if (n === 0) {
        zeroCount++
      } else {
        if (zeroCount > 0) {
          result += cnNums[0]
        }
        zeroCount = 0
        result += cnNums[n] + cnIntUnits[m]
      }
      if (m === 0 && zeroCount < 4) {
        result += cnBigUnits[Math.floor(q)]
      }
    }
    result += '圆'
  } else {
    result = '零圆'
  }
  if (decPart !== '00') {
    for (let i = 0; i < 2; i++) {
      const n = parseInt(decPart.charAt(i))
      if (n !== 0) {
        result += cnNums[n] + cnDecUnits[i]
      }
    }
  } else {
    result += '整'
  }
  return result
}

export function filterObj(obj: Record<string, any>) {
  if (!(typeof obj === 'object')) {
    return
  }
  for (const key in obj) {
    if (Object.prototype.hasOwnProperty.call(obj, key) && (obj[key] == null || obj[key] === undefined || obj[key] === '')) {
      delete obj[key]
    }
  }
  return obj
}

/**
 * 安全的四则运算表达式求值（替代 eval / new Function）。
 *
 * 设计器「宽度比例」等配置允许输入 `0.5`、`1/3`、`(1+1)/4` 之类的简单算式，
 * 但绝不能把用户输入交给 JavaScript 解释器执行。本实现仅接受数字、+ - * /、
 * 括号、小数点与空白，用递归下降解析器完成求值，不支持变量、函数调用、
 * 属性访问、字符串或任何其它语法，从根源上避免任意代码执行。
 *
 * @param {string|number} expression 算术表达式
 * @returns {number} 求值结果；非法表达式或不可解析时返回 NaN
 */
export function evalArithmetic(expression) {
  if (typeof expression === 'number') {
    return Number.isFinite(expression) ? expression : NaN;
  }
  const text = String(expression == null ? '' : expression).trim();
  if (!text) return NaN;
  // 严格字符白名单：先做整体拦截，避免任何标识符/引号/中括号等漏入
  if (!/^[\d\s.()+\-*/]+$/.test(text)) return NaN;

  const tokens = [];
  let pos = 0;
  while (pos < text.length) {
    const match = /^\s*(\d+(?:\.\d+)?|[()+\-*/])\s*/.exec(text.slice(pos));
    if (!match) return NaN;
    tokens.push(match[1]);
    pos += match[0].length;
  }

  let index = 0;
  const peek = () => tokens[index];
  const take = () => tokens[index++];

  const parseFactor = () => {
    const token = take();
    if (token === '(') {
      const value = parseExpression();
      if (take() !== ')') return NaN;
      return value;
    }
    if (token === '-' || token === '+') {
      const value = parseFactor();
      return token === '-' ? -value : value;
    }
    if (token == null || !/^\d+(?:\.\d+)?$/.test(token)) return NaN;
    return Number(token);
  };

  const parseTerm = () => {
    let value = parseFactor();
    while (peek() === '*' || peek() === '/') {
      const op = take();
      const right = parseFactor();
      value = op === '*' ? value * right : value / right;
    }
    return value;
  };

  const parseExpression = () => {
    let value = parseTerm();
    while (peek() === '+' || peek() === '-') {
      const op = take();
      const right = parseTerm();
      value = op === '+' ? value + right : value - right;
    }
    return value;
  };

  const result = parseExpression();
  if (index !== tokens.length || !Number.isFinite(result)) return NaN;
  return result;
}

export default evalArithmetic;

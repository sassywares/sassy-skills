// Internal bridge, not an execution or approval API.
import { readConfig } from './config.mjs';

export function main([mode, file, key, ...extra]) {
  if (typeof readConfig !== 'function') throw new Error('missing runtime readConfig');
  const parts = key ? key.split('.') : [];
  if (mode !== 'validate' || !file || extra.length || parts.includes('')) {
    console.error('usage: detect.sh [--root DIR] --validate-config[=KEY]');
    return 2;
  }

  try {
    const { declarations, issues } = readConfig(file);
    if (issues.length) {
      for (const issue of issues) console.error(`${file}: ${issue.path.join('.')}: ${issue.reason}`);
      return 1;
    }
    const result = { valid: true };
    if (parts.length) {
      let value = declarations;
      for (const part of parts) {
        if (!value || typeof value !== 'object' || Array.isArray(value) || !Object.hasOwn(value, part)) {
          throw new Error(`${key}: not declared in this file`);
        }
        value = value[part];
      }
      result.value = value;
    }
    console.log(JSON.stringify(result));
    return 0;
  } catch (error) {
    console.error(`${file}: ${error.message}`);
    return 1;
  }
}

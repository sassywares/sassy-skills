// generated_by: starcrew-setup@1.0.0
import { bootstrap } from './runtime/install.mjs';
try {
  const [action, name, ...extra] = process.argv.slice(2);
  if (extra.length) throw new Error('usage: bootstrap.mjs install|remove [command-name]');
  console.log(bootstrap(action, name));
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}

const fs = require('fs');
fs.rmSync('dist', { recursive: true, force: true });
fs.cpSync('src', 'dist', { recursive: true });
const sha = (process.env.GITHUB_SHA || 'local').slice(0, 7);
const time = new Date().toISOString();
const f = 'dist/index.html';
fs.writeFileSync(f, fs.readFileSync(f, 'utf8')
  .replaceAll('{{COMMIT}}', sha)
  .replaceAll('{{BUILD_TIME}}', time));
console.log('Built', sha, time);
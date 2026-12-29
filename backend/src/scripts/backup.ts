import { execFile } from 'node:child_process';
import crypto from 'node:crypto';
import fs from 'node:fs/promises';
import path from 'node:path';
import { promisify } from 'node:util';
import { loadDefaultBackendEnvFiles, loadEnv } from '../config/env.js';

const execFileAsync = promisify(execFile);

async function sha256File(filePath: string): Promise<string> {
  const data = await fs.readFile(filePath);
  return crypto.createHash('sha256').update(data).digest('hex');
}

async function copyDirRecursive(src: string, dest: string): Promise<number> {
  let count = 0;
  try {
    const entries = await fs.readdir(src, { withFileTypes: true });
    await fs.mkdir(dest, { recursive: true });
    for (const entry of entries) {
      const srcPath = path.join(src, entry.name);
      const destPath = path.join(dest, entry.name);
      if (entry.isDirectory()) {
        count += await copyDirRecursive(srcPath, destPath);
      } else if (entry.isFile()) {
        await fs.copyFile(srcPath, destPath);
        count += 1;
      }
    }
  } catch (err) {
    if ((err as NodeJS.ErrnoException).code !== 'ENOENT') throw err;
  }
  return count;
}

async function main() {
  loadDefaultBackendEnvFiles();
  const env = loadEnv();
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const backupRoot = path.resolve(process.env.BACKUP_DIR ?? './backups');
  const targetDir = path.join(backupRoot, `fintrack-backup-${stamp}`);
  await fs.mkdir(targetDir, { recursive: true });

  const manifest: Record<string, unknown> = {
    createdAt: new Date().toISOString(),
    storageMode: env.STORAGE_MODE,
    databaseMode: env.DATABASE_URL ? 'postgres' : 'local_json',
  };

  if (env.DATABASE_URL) {
    const dumpPath = path.join(targetDir, 'database.sql');
    await execFileAsync('pg_dump', ['--format=plain', '--no-owner', '--no-acl', '--file', dumpPath, env.DATABASE_URL]);
    manifest.databaseFile = 'database.sql';
    manifest.databaseSha256 = await sha256File(dumpPath);
  } else {
    const localStore = path.resolve(env.LOCAL_STORE_FILE);
    const destStore = path.join(targetDir, 'local-store.json');
    await fs.copyFile(localStore, destStore);
    manifest.databaseFile = 'local-store.json';
    manifest.databaseSha256 = await sha256File(destStore);
  }

  if (env.STORAGE_MODE === 'local') {
    const receiptsDest = path.join(targetDir, 'receipts');
    const copied = await copyDirRecursive(path.resolve(env.LOCAL_UPLOAD_DIR), receiptsDest);
    manifest.receiptsCopied = copied;
  } else {
    manifest.receiptsNote = `Remote bucket ${env.S3_BUCKET} should have versioning/backup enabled separately.`;
  }

  const manifestPath = path.join(targetDir, 'manifest.json');
  await fs.writeFile(manifestPath, JSON.stringify(manifest, null, 2), 'utf8');
  console.info(`Backup created at ${targetDir}`);
}

main().catch((err) => {
  console.error('Backup failed:', err instanceof Error ? err.message : err);
  process.exit(1);
});

export interface AppEnv {
  port: number;
  database: {
    host: string;
    port: number;
    user: string;
    password: string;
    name: string;
  };
}

export interface EnvIssue {
  setting: string;
  problem: 'missing' | 'empty' | 'placeholder' | 'malformed';
}

// Messages name the setting only; values are never echoed because they may be secrets.
export class EnvValidationError extends Error {
  constructor(readonly issues: EnvIssue[]) {
    super(
      `Invalid environment configuration:\n${issues
        .map((issue) => `  - ${issue.setting}: ${issue.problem}`)
        .join('\n')}\nSee .env.example for the expected settings.`,
    );
    this.name = 'EnvValidationError';
  }
}

type Source = Record<string, string | undefined>;

const PLACEHOLDERS = new Set(['change_me', 'changeme', 'your_password_here']);
const IDENTIFIER = /^[A-Za-z_][A-Za-z0-9_-]{0,62}$/;

function parsePort(value: string): number | undefined {
  if (!/^\d{1,5}$/.test(value)) return undefined;
  const port = Number(value);
  return port >= 1 && port <= 65535 ? port : undefined;
}

export function loadEnv(source: Source = process.env): AppEnv {
  const issues: EnvIssue[] = [];

  const read = (setting: string, required: boolean): string | undefined => {
    const raw = source[setting];
    if (raw === undefined) {
      if (required) issues.push({ setting, problem: 'missing' });
      return undefined;
    }
    const value = raw.trim();
    if (value === '') {
      issues.push({ setting, problem: 'empty' });
      return undefined;
    }
    if (PLACEHOLDERS.has(value.toLowerCase())) {
      issues.push({ setting, problem: 'placeholder' });
      return undefined;
    }
    return value;
  };

  const identifier = (setting: string): string | undefined => {
    const value = read(setting, true);
    if (value !== undefined && !IDENTIFIER.test(value)) {
      issues.push({ setting, problem: 'malformed' });
      return undefined;
    }
    return value;
  };

  const port = (setting: string, fallback: number): number | undefined => {
    const value = read(setting, false);
    if (value === undefined) return source[setting] === undefined ? fallback : undefined;
    const parsed = parsePort(value);
    if (parsed === undefined) issues.push({ setting, problem: 'malformed' });
    return parsed;
  };

  const user = identifier('POSTGRES_USER');
  const name = identifier('POSTGRES_DB');
  const password = read('POSTGRES_PASSWORD', true);
  const host = read('POSTGRES_HOST', false) ?? 'localhost';
  const databasePort = port('POSTGRES_PORT', 5432);
  const appPort = port('PORT', 3000);

  if (
    issues.length > 0 ||
    user === undefined ||
    name === undefined ||
    password === undefined ||
    databasePort === undefined ||
    appPort === undefined
  ) {
    throw new EnvValidationError(issues);
  }

  return {
    port: appPort,
    database: { host, port: databasePort, user, password, name },
  };
}

// Long body lines (URLs, GitHub's squash summaries) only warn; the header rules stay errors.
export default {
  extends: ['@commitlint/config-conventional'],
  rules: { 'body-max-line-length': [1, 'always', 100] },
};

module.exports = {
  root: true,
  env: { browser: true, es2022: true },
  parserOptions: { sourceType: 'module', ecmaFeatures: { jsx: true } },
  plugins: ['react-hooks'],
  overrides: ['ts', 'tsx'].map(ext => ({
    files: ['*.' + ext],
    parser: '@babel/eslint-parser',
    parserOptions: {
      requireConfigFile: false,
      babelOptions: { plugins: [['@babel/plugin-syntax-typescript', { isTSX: ext === 'tsx' }]] }
    }
  })),
  rules: {
    'no-dupe-keys': 'error',
    'no-unreachable': 'error',
    'no-unsafe-finally': 'error',
    'no-constant-condition': ['error', { checkLoops: false }],
    'react-hooks/rules-of-hooks': 'error'
  }
}

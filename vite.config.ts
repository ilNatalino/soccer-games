import { defineConfig, runnerImport } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue(), {
    name: 'challenge-files',
    apply: 'build',
    async generateBundle() {
      // strikerapi.ts relies on import.meta.glob, so the files are computed by a Vite module runner.
      const { module } = await runnerImport<typeof import('./src/challenge-files')>('/src/challenge-files.ts', {
        configFile: false,
        root: this.environment.config.root,
        logLevel: 'silent',
      })
      for (const [name, file] of Object.entries(module.challengeFiles())) {
        this.emitFile({ type: 'asset', fileName: `sfide/${name}`, source: JSON.stringify(file) })
      }
    },
  }],
})

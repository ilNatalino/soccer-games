import { defineConfig, runnerImport, type Rolldown } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  build: { rolldownOptions: { input: ['index.html', 'identikit/index.html'] } },
  plugins: [vue(), {
    name: 'challenge-files',
    apply: 'build',
    generateBundle: {
      // Without it identikit/index.html would not be in the bundle yet.
      order: 'post',
      async handler(_, bundle) {
        // strikerapi.ts relies on import.meta.glob, so the files are computed by a Vite module runner.
        const { module } = await runnerImport<typeof import('./src/challenge-files')>('/src/challenge-files.ts', {
          configFile: false,
          root: this.environment.config.root,
          logLevel: 'silent',
        })
        for (const [folder, files] of Object.entries({ sfide: module.challengeFiles(), giocatore: module.playerFiles() })) {
          for (const [name, file] of Object.entries(files)) {
            this.emitFile({ type: 'asset', fileName: `${folder}/${name}`, source: JSON.stringify(file) })
          }
        }
        const { source } = bundle['identikit/index.html'] as Rolldown.OutputAsset
        for (const [date, page] of Object.entries(module.playerPages(String(source)))) {
          this.emitFile({ type: 'asset', fileName: `identikit/${date}/index.html`, source: page })
        }
      },
    },
  }],
})

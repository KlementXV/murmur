import { useEffect, useRef, useState, type ReactNode } from 'react'
import { Check, CodeXml, Copy, Workflow } from 'lucide-react'
import type { Mounted } from 'pele/lazy'
import { useCopy } from './use-copy'

// Mermaid diagrams, drawn by Pele (https://pele.run): small, synchronous, and
// themed by CSS variables (markdown.css), so switching between light and dark
// needs no redraw. Pele, and each type of diagram, load once one appears.
let pele: Promise<typeof import('pele/lazy')> | undefined
const loadPele = () => (pele ??= import('pele/lazy'))

// What an agent writes is untrusted: no links or images (an image is a request
// as soon as it's drawn), and no icons, whose markup Pele doesn't filter.
const SAFE = { links: false, images: false, zoom: 'auto' } as const

/**
 * A ```mermaid fence, drawn. While it streams, and when Pele can't draw it,
 * the code block shows instead (`fallback`), so a reply never loses its text.
 */
export function Diagram({ code, incomplete, fallback }: { code: string; incomplete: boolean; fallback: ReactNode }) {
  const box = useRef<HTMLDivElement>(null)
  // The text Pele couldn't draw. Other text (an edit) gets another try.
  const [failed, setFailed] = useState<string | null>(null)
  const [showCode, setShowCode] = useState(false)
  const { copied, copy } = useCopy()

  useEffect(() => {
    // Fetch Pele while the fence is still streaming, so the diagram is ready when it closes.
    if (incomplete) return void loadPele().catch(() => {})
    const element = box.current
    if (!element || showCode) return
    let live = true
    let mounted: Mounted | undefined
    loadPele()
      .then(async ({ detectType, load, mount }) => {
        let type = null
        try {
          type = detectType(code)
        } catch {
          // Unknown text: shown as code.
        }
        const known = await load(type)
        if (!live) return
        if (!known) return setFailed(code)
        mounted = mount(element, code, SAFE)
        if (!mounted.result) setFailed(code)
      })
      .catch(() => live && setFailed(code))
    return () => {
      live = false
      mounted?.destroy()
      element.replaceChildren()
    }
  }, [code, incomplete, showCode, failed])

  if (incomplete || failed === code) return fallback

  return (
    <div className="md-code md-diagram" data-streamdown="code-block">
      <div className="md-code-head">
        <span>diagram</span>
        <span className="md-code-actions">
          <button
            type="button"
            className="md-code-copy pressable"
            onClick={() => setShowCode((s) => !s)}
            aria-pressed={showCode}
            aria-label={showCode ? 'Show diagram' : 'Show code'}
          >
            {showCode ? <Workflow size={14} strokeWidth={1.75} /> : <CodeXml size={14} strokeWidth={1.75} />}
            <span>{showCode ? 'Diagram' : 'Code'}</span>
          </button>
          <button type="button" className="md-code-copy pressable" onClick={() => copy(code)} aria-label={copied ? 'Copied' : 'Copy code'}>
            {copied ? <Check size={14} strokeWidth={2} /> : <Copy size={14} strokeWidth={1.75} />}
            <span>{copied ? 'Copied' : 'Copy'}</span>
          </button>
        </span>
      </div>
      {showCode ? (
        <pre>
          <code>{code}</code>
        </pre>
      ) : (
        <div ref={box} className="md-diagram-body" />
      )}
    </div>
  )
}

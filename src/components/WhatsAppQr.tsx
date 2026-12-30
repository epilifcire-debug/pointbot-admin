import { useEffect, useState } from 'react'
import qrcode from 'qrcode-generator'
import { supabase } from '../lib/supabase'
import { botStatusView, type BotStatusData } from '../lib/botStatus'

const POLL_MS = 4_000                                              // o QR do WhatsApp troca a cada ~20 s

function qrImage(text: string) {
  const qr = qrcode(0, 'L')
  qr.addData(text)
  qr.make()
  return qr.createDataURL(6, 24)
}

export default function WhatsAppQr() {
  const [data, setData] = useState<BotStatusData | null>(null)
  const [qr, setQr] = useState<string | null>(null)
  const [failed, setFailed] = useState(false)

  useEffect(() => {
    let alive = true
    const load = async () => {
      if (document.visibilityState !== 'visible') return
      const [s, q] = await Promise.all([supabase.rpc('get_bot_status'), supabase.rpc('get_bot_qr')])
      if (!alive) return
      setFailed(Boolean(s.error || q.error))
      setData(s.error ? null : (s.data as BotStatusData))
      setQr(q.error ? null : (q.data as string | null))
    }
    void load()
    const poll = setInterval(() => void load(), POLL_MS)
    return () => { alive = false; clearInterval(poll) }
  }, [])

  const v = botStatusView(data, 0, failed)
  const showQr = v.tone === 'bad' && qr

  return (
    <section className="rounded-2xl border border-line bg-surface p-4 sm:p-6">
      <h2 className="font-bold">WhatsApp do bot</h2>
      <p role="status" className={`mt-1 text-sm font-semibold ${{ ok: 'text-mint', bad: 'text-alert', off: 'text-muted' }[v.tone]}`}>
        {v.label}{v.tone === 'ok' && data?.phone ? ` (${data.phone})` : ''}
      </p>
      {showQr ? (
        <div className="mt-4 flex flex-col items-center gap-5 sm:flex-row sm:items-start">
          <img src={qrImage(qr)} alt="QR Code para conectar o WhatsApp do bot" className="w-full max-w-72 rounded-xl bg-white [image-rendering:pixelated]" />
          <div className="text-sm">
            <ol className="list-decimal space-y-2 pl-5">
              <li>No celular do número do bot, abra o WhatsApp.</li>
              <li>Toque em <b>Aparelhos conectados</b> e em <b>Conectar um aparelho</b>.</li>
              <li>Aponte a câmera para este QR Code.</li>
            </ol>
            <p className="mt-3 text-muted">O código troca sozinho em poucos segundos. Não envie foto dele: quem ler conecta no WhatsApp da empresa.</p>
          </div>
        </div>
      ) : (
        <p className="mt-3 text-sm text-muted">{v.tone === 'bad' ? 'Aguardando o bot enviar um QR Code novo. Ele aparece aqui sozinho.' : v.hint}</p>
      )}
    </section>
  )
}

// El servidor de salas de Sobremesa, para cualquier juego: junta a dos móviles y pasa lo que dice uno al otro. No mira ni guarda la partida.
//
// wss://…/sala/CODIGO?llave=…  abre la sala, o vuelve a ella. Contesta 'abierta' u 'ocupada'.
// wss://…/sala/CODIGO          entra en ella. Contesta '+', 'llena', 'ausente' (quien abrió volverá) o 'nadie'.
// A quien abrió le llega '+' cuando entra alguien y '-' cuando se va. Si manda '-', echa a quien entró; si manda 'x', cierra la sala.
import { DurableObject } from 'cloudflare:workers';

const HORAS = 3, LARGO = 60000;

export default {
  async fetch(pide, env) {
    const m = new URL(pide.url).pathname.match(/^\/sala\/([BCDFGHJKLMNPQRSTVWXZ]{6})$/);
    if (!m) return new Response('Sobremesa', { status: 404 });
    if (pide.headers.get('Upgrade') !== 'websocket') return new Response('Esto es para la app.', { status: 426 });
    const { success } = await env.FRENO.limit({ key: pide.headers.get('CF-Connecting-IP') ?? 'nadie' });
    if (!success) return new Response('Demasiadas llamadas.', { status: 429 });
    return env.SALA.get(env.SALA.idFromName(m[1])).fetch(pide);
  },
};

export class Sala extends DurableObject {
  async fetch(pide) {
    const llave = new URL(pide.url).searchParams.get('llave'), [suya, mia] = Object.values(new WebSocketPair());
    const quien = llave ? 'abre' : 'entra';
    let dice, vale = false;
    if (llave) {
      const antes = await this.ctx.storage.get('llave');
      vale = llave.length === 20 && (!antes || antes === llave);
      dice = vale ? 'abierta' : 'ocupada';
    } else {
      vale = this.uno('abre') !== undefined && this.uno('entra') === undefined;
      dice = vale ? '+' : this.uno('abre') ? 'llena' : (await this.ctx.storage.get('llave')) ? 'ausente' : 'nadie';
    }
    if (!vale) {
      mia.accept();
      mia.send(dice);
      mia.close(1000, dice);
      return new Response(null, { status: 101, webSocket: suya });
    }
    if (llave) {
      // Quien vuelve sustituye a su conexión de antes; quien estaba dentro volverá a entrar.
      for (const w of this.ctx.getWebSockets()) this.fuera(w);
      await this.ctx.storage.put('llave', llave);
      await this.ctx.storage.setAlarm(Date.now() + HORAS * 3600e3);
    }
    this.ctx.acceptWebSocket(mia, [quien]);
    mia.serializeAttachment({ quien });
    mia.send(dice);
    if (!llave) this.uno('abre')?.send('+');
    return new Response(null, { status: 101, webSocket: suya });
  }

  /// La conexión viva de quien abre o de quien entra.
  uno(quien) {
    return this.ctx.getWebSockets(quien).find((w) => w.readyState === 1 && !w.deserializeAttachment().fuera);
  }

  fuera(w) {
    w.serializeAttachment({ ...w.deserializeAttachment(), fuera: true });
    try {
      w.close(1000, 'fuera');
    } catch {}
  }

  async webSocketMessage(w, x) {
    const { quien, fuera } = w.deserializeAttachment();
    if (fuera) return;
    if (typeof x !== 'string' || x.length > LARGO) return w.close(1009, 'largo');
    if (quien === 'abre' && x === '-') {
      const otro = this.uno('entra');
      return otro && this.fuera(otro);
    }
    if (quien === 'abre' && x === 'x') {
      for (const s of this.ctx.getWebSockets()) this.fuera(s);
      return this.ctx.storage.deleteAll();
    }
    // Las señales de la sala solo las dice la sala.
    if (x.length < 2) return;
    this.uno(quien === 'abre' ? 'entra' : 'abre')?.send(x);
  }

  async webSocketClose(w) {
    const { quien, fuera } = w.deserializeAttachment();
    if (fuera) return;
    this.fuera(w);
    if (quien === 'entra') return this.uno('abre')?.send('-');
    // Sin quien abrió no hay partida: el otro móvil se queda intentando volver hasta que haya sala.
    const otro = this.uno('entra');
    if (otro) this.fuera(otro);
  }

  webSocketError(w) {
    return this.webSocketClose(w);
  }

  async alarm() {
    if (this.ctx.getWebSockets().length) return this.ctx.storage.setAlarm(Date.now() + HORAS * 3600e3);
    await this.ctx.storage.deleteAll();
  }
}

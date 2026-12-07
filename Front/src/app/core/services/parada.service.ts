import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

export type ModalidadTransporte =
  | 'metro'
  | 'autobus'
  | 'embarcadero_lacustre'
  | 'embarcadero_costero'
  | 'transporte_por_cable';

export type NivelAdecuacion = 'no_adaptada' | 'parcialmente_adaptada' | 'adaptada';

export type EstadoParada = 'activa' | 'en_mantenimiento' | 'fuera_de_servicio';

export interface ParadaVista {
  codigo_terminal: string;
  nombre: string;
  modalidad_transporte: ModalidadTransporte;
  tarifa_basica: number;
  nivel_adecuacion: NivelAdecuacion;
  estado_disponibilidad: EstadoParada;
  hora_apertura: string;
  hora_cierre: string;
  frecuencia_promedio: number;
  capacidad_maxima_aforo: number;
  latitud: number;
  longitud: number;
  nombre_estado: string;
  nombre_municipio: string;
  vias: string | null;
  hitos_cercanos: string | null;
}

export interface ParadaDetalleEdicion {
  elevacion: number;
  techo_marquesina: boolean;
  iluminacion_nocturna: boolean;
  taquilla: boolean;
  vigilancia: boolean;
  estacionamiento_transferencia: boolean;
  resguardo_bicicletas: boolean;
  viasIds: number[];
  hitosIds: number[];
}

export interface ParadaPayload {
  codigo_terminal?: string;
  nombre: string;
  modalidad_transporte: ModalidadTransporte;
  tarifa_basica: number;
  nivel_adecuacion: NivelAdecuacion;
  latitud: number;
  longitud: number;
  elevacion: number;
  hora_apertura: string;
  hora_cierre: string;
  estado_disponibilidad: EstadoParada;
  frecuencia_promedio: number;
  capacidad_maxima_aforo: number;
  techo_marquesina: boolean;
  iluminacion_nocturna: boolean;
  taquilla: boolean;
  vigilancia: boolean;
  estacionamiento_transferencia: boolean;
  resguardo_bicicletas: boolean;
  nombre_estado: string;
  nombre_municipio: string;
  vias: number[];
  hitos: number[];
}

@Injectable({ providedIn: 'root' })
export class ParadaService {
  private readonly sb = inject(SupabaseService);

  listar(): Promise<ParadaVista[]> {
    return this.sb.select<ParadaVista>('v_paradas');
  }

  async obtenerDetalleEdicion(codigoTerminal: string): Promise<ParadaDetalleEdicion> {
    const [paradaRes, viasRes, hitosRes] = await Promise.all([
      this.sb
        .client.from('parada')
        .select(
          'elevacion, techo_marquesina, iluminacion_nocturna, taquilla, vigilancia, estacionamiento_transferencia, resguardo_bicicletas',
        )
        .eq('codigo_terminal', codigoTerminal)
        .single(),
      this.sb.client.from('parada_via').select('id_via').eq('codigo_terminal', codigoTerminal),
      this.sb.client.from('parada_hito').select('id_hito').eq('codigo_terminal', codigoTerminal),
    ]);

    if (paradaRes.error) throw new Error(paradaRes.error.message);
    if (viasRes.error) throw new Error(viasRes.error.message);
    if (hitosRes.error) throw new Error(hitosRes.error.message);

    const p = paradaRes.data as Record<string, unknown>;
    return {
      elevacion: Number(p['elevacion']),
      techo_marquesina: Boolean(p['techo_marquesina']),
      iluminacion_nocturna: Boolean(p['iluminacion_nocturna']),
      taquilla: Boolean(p['taquilla']),
      vigilancia: Boolean(p['vigilancia']),
      estacionamiento_transferencia: Boolean(p['estacionamiento_transferencia']),
      resguardo_bicicletas: Boolean(p['resguardo_bicicletas']),
      viasIds: (viasRes.data ?? []).map((r) => Number(r['id_via'])),
      hitosIds: (hitosRes.data ?? []).map((r) => Number(r['id_hito'])),
    };
  }

  crear(payload: ParadaPayload): Promise<string> {
    return this.sb.rpc<string>('fn_crear_parada', { p: payload });
  }

  actualizar(codigoTerminal: string, payload: ParadaPayload): Promise<void> {
    return this.sb.rpc<void>('fn_actualizar_parada', {
      p_codigo: codigoTerminal,
      p: payload,
    });
  }

  eliminar(codigoTerminal: string): Promise<void> {
    return this.sb.rpc<void>('fn_eliminar_parada', {
      p_codigo: codigoTerminal,
    });
  }
}

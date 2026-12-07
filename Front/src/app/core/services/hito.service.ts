import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

export type EstadoHito =
  | 'disponible'
  | 'en_restauracion'
  | 'clausurado_temporalmente'
  | 'cerrado_permanentemente';

export type Conservacion = 'bueno' | 'regular' | 'deteriorado' | 'critico';

export interface HitoVista {
  id_hito: number;
  nombre_hito: string;
  nombre_estado: string;
  nombre_municipio: string;
  nombre_parroquia: string;
  estado_operativo: EstadoHito;
  estado_conservacion: Conservacion;
  libre_acceso: boolean;
  latitud: number;
  longitud: number;
  elevacion: number;
  altura_estructura: number | null;
  id_via: number;
  via: string;
  categorias: string | null;
}

export interface HitoHorario {
  id_hito?: number;
  dia: number;
  hora_apertura: string;
  hora_cierre: string;
}

export interface HitoPayload {
  nombre_estado: string;
  nombre_municipio: string;
  nombre_parroquia: string;
  nombre_hito: string;
  estado_operativo: EstadoHito;
  estado_conservacion: Conservacion;
  libre_acceso: boolean;
  latitud: number;
  longitud: number;
  elevacion: number;
  altura_estructura: number | null;
  id_via: number;
  categorias: number[];
  horarios: HitoHorario[];
}

export interface HitoDetalleEdicion {
  categoriasIds: number[];
  horarios: HitoHorario[];
}

@Injectable({ providedIn: 'root' })
export class HitoService {
  private readonly sb = inject(SupabaseService);

  listar(): Promise<HitoVista[]> {
    return this.sb.select<HitoVista>('v_hitos');
  }

  async obtenerDetalleEdicion(idHito: number): Promise<HitoDetalleEdicion> {
    const [catRes, horRes] = await Promise.all([
      this.sb.client.from('hito_categoria').select('id_categoria').eq('id_hito', idHito),
      this.sb
        .client.from('hito_horario')
        .select('dia, hora_apertura, hora_cierre')
        .eq('id_hito', idHito)
        .order('dia', { ascending: true }),
    ]);

    if (catRes.error) throw new Error(catRes.error.message);
    if (horRes.error) throw new Error(horRes.error.message);

    const categoriasIds = (catRes.data ?? []).map((r) => Number(r['id_categoria']));
    const horarios = (horRes.data ?? []).map((h) => ({
      dia: Number(h['dia']),
      hora_apertura: String(h['hora_apertura']).slice(0, 5),
      hora_cierre: String(h['hora_cierre']).slice(0, 5),
    }));

    return { categoriasIds, horarios };
  }

  crear(payload: HitoPayload): Promise<number> {
    return this.sb.rpc<number>('fn_crear_hito', { p: payload });
  }

  actualizar(idHito: number, payload: HitoPayload): Promise<void> {
    return this.sb.rpc<void>('fn_actualizar_hito', { p_id: idHito, p: payload });
  }

  eliminar(idHito: number): Promise<void> {
    return this.sb.rpc<void>('fn_eliminar_hito', { p_id: idHito });
  }
}

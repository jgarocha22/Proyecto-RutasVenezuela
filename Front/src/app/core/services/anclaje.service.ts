import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

export interface AnclajeVista {
  id_anclaje: number;
  id_hito: number;
  nombre_hito: string;
  id_recurso_3d: string;
  latitud: number;
  longitud: number;
  radio_activacion: number;
  escala_visualizacion: number;
  azimut: number;
  inclinacion: number;
  rotacion: number;
  altitud_suelo: number;
  elevacion_suelo: number;
}

export interface AnclajePayload {
  id_hito: number;
  id_recurso_3d: string;
  latitud: number;
  longitud: number;
  altitud_suelo: number;
  elevacion_suelo: number;
  azimut: number;
  inclinacion: number;
  rotacion: number;
  radio_activacion: number;
  escala_visualizacion: number;
}

@Injectable({ providedIn: 'root' })
export class AnclajeService {
  private readonly sb = inject(SupabaseService);

  listar(): Promise<AnclajeVista[]> {
    return this.sb.select<AnclajeVista>('v_anclajes');
  }

  crear(payload: AnclajePayload): Promise<number> {
    return this.sb.rpc<number>('fn_crear_anclaje', { p: payload });
  }

  actualizar(idAnclaje: number, payload: AnclajePayload): Promise<void> {
    return this.sb.rpc<void>('fn_actualizar_anclaje', { p_id: idAnclaje, p: payload });
  }

  eliminar(idAnclaje: number): Promise<void> {
    return this.sb.rpc<void>('fn_eliminar_anclaje', { p_id: idAnclaje });
  }
}

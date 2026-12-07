import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

export interface EventoVista {
  id_evento: number;
  nombre: string;
  fecha_inicio: string;
  fecha_fin: string;
  id_hito: number;
  nombre_hito: string;
  en_curso: boolean;
}

@Injectable({ providedIn: 'root' })
export class EventoService {
  private readonly sb = inject(SupabaseService);

  listar(): Promise<EventoVista[]> {
    return this.sb.select<EventoVista>('v_eventos');
  }

  crear(nombre: string, inicio: string, fin: string, idHito: number): Promise<number> {
    return this.sb.rpc<number>('fn_crear_evento', {
      p_nombre: nombre,
      p_inicio: inicio,
      p_fin: fin,
      p_hito: idHito,
    });
  }

  actualizar(idEvento: number, nombre: string, inicio: string, fin: string): Promise<void> {
    return this.sb.rpc<void>('fn_actualizar_evento', {
      p_id: idEvento,
      p_nombre: nombre,
      p_inicio: inicio,
      p_fin: fin,
    });
  }

  eliminar(idEvento: number): Promise<void> {
    return this.sb.rpc<void>('fn_eliminar_evento', {
      p_id: idEvento,
    });
  }
}

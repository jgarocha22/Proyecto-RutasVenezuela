import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

export type TipoVia =
  | 'calle'
  | 'avenida'
  | 'bulevar'
  | 'camineria'
  | 'sendero'
  | 'escalinata'
  | 'puente';

export type EstadoVia = 'habilitada' | 'cierre_parcial' | 'cierre_total';

export interface Via {
  id_via: number;
  nombre_tramo: string;
  tipo: TipoVia;
  condiciones_terreno: string;
  estado: EstadoVia;
  elevacion_inicio: number;
  elevacion_fin: number;
  nombre_estado: string;
  nombre_municipio: string;
  id_afectado: number;
}

@Injectable({ providedIn: 'root' })
export class ViaService {
  private readonly sb = inject(SupabaseService);

  listar(): Promise<Via[]> {
    return this.sb.select<Via>('via');
  }
}

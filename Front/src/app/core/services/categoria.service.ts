import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

export interface Categoria {
  id_categoria: number;
  nombre: string;
}

export interface HitoCategoriaRel {
  id_hito: number;
  id_categoria: number;
}

export interface CategoriaResumen extends Categoria {
  cantidad_hitos: number;
  hitos_nombres: string;
}

@Injectable({ providedIn: 'root' })
export class CategoriaService {
  private readonly sb = inject(SupabaseService);

  listar(): Promise<Categoria[]> {
    return this.sb.select<Categoria>('categoria');
  }

  listarRelacionesHitos(): Promise<HitoCategoriaRel[]> {
    return this.sb.select<HitoCategoriaRel>('hito_categoria');
  }

  crear(nombre: string, hitosIds: number[] | null): Promise<number> {
    return this.sb.rpc<number>('fn_crear_categoria', {
      p_nombre: nombre,
      p_hitos: hitosIds && hitosIds.length > 0 ? hitosIds : null,
    });
  }

  actualizar(id: number, nombre: string): Promise<void> {
    return this.sb.rpc<void>('fn_actualizar_categoria', {
      p_id: id,
      p_nombre: nombre,
    });
  }

  eliminar(id: number): Promise<void> {
    return this.sb.rpc<void>('fn_eliminar_categoria', {
      p_id: id,
    });
  }
}

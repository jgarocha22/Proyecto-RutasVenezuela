import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

export interface Territorio {
  nombre_estado: string;
  nombre_municipio: string;
  nombre_parroquia: string;
}

@Injectable({ providedIn: 'root' })
export class TerritorioService {
  private readonly sb = inject(SupabaseService);

  listar(): Promise<Territorio[]> {
    return this.sb.select<Territorio>('v_territorio');
  }

  crear(estado: string, municipio: string, parroquia: string): Promise<void> {
    return this.sb.rpc<void>('fn_crear_territorio', {
      p_estado: estado,
      p_municipio: municipio,
      p_parroquia: parroquia,
    });
  }

  eliminar(estado: string, municipio: string, parroquia: string): Promise<void> {
    return this.sb.rpc<void>('fn_eliminar_parroquia', {
      p_estado: estado,
      p_municipio: municipio,
      p_parroquia: parroquia,
    });
  }

  /**
   * La base de datos no provee fn_actualizar_territorio:
   * para editar se elimina la parroquia anterior y se vuelve a crear.
   * Si la creación falla después de eliminar, intenta restaurar el registro original.
   */
  async actualizar(anterior: Territorio, nuevo: Territorio): Promise<void> {
    if (
      anterior.nombre_estado === nuevo.nombre_estado &&
      anterior.nombre_municipio === nuevo.nombre_municipio &&
      anterior.nombre_parroquia === nuevo.nombre_parroquia
    ) {
      return;
    }

    await this.eliminar(
      anterior.nombre_estado,
      anterior.nombre_municipio,
      anterior.nombre_parroquia,
    );

    try {
      await this.crear(nuevo.nombre_estado, nuevo.nombre_municipio, nuevo.nombre_parroquia);
    } catch (err) {
      try {
        await this.crear(
          anterior.nombre_estado,
          anterior.nombre_municipio,
          anterior.nombre_parroquia,
        );
      } catch {
        // Si la restauración también falla, propagamos el error original de la creación.
      }
      throw err;
    }
  }
}

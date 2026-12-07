import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

export interface Rep01AfluenciaHito {
  id_hito: number;
  nombre_hito: string;
  nombre_estado: string;
  nombre_municipio: string;
  total_visitas: number;
  visitantes_distintos: number;
  ultima_visita: string | null;
  posicion: number;
}

export interface Rep04ExperienciaGuia {
  registro_turistico_nacional: string;
  codigo_licencia: string;
  id_usuario: number;
  titulo_representativo: string;
  fecha_activacion: string;
  fecha_vencimiento: string;
  estado_experiencia: string;
  precio_total: number;
  cupo_maximo: number;
  sesiones: number;
  reservados: number;
  asistentes: number;
  ingresos: number;
}

export interface Rep06RutaMejorEvaluada {
  nombre_estado: string;
  nombre_municipio: string;
  id_ruta: number;
  nombre_ruta: string;
  tipo: string;
  total_evaluaciones: number;
  calificacion_promedio: number;
  seguridad_promedio: number;
  posicion_municipio: number;
}

@Injectable({ providedIn: 'root' })
export class ReporteService {
  private readonly sb = inject(SupabaseService);

  rep01AfluenciaHito(): Promise<Rep01AfluenciaHito[]> {
    return this.sb.select<Rep01AfluenciaHito>('rep01_afluencia_hito');
  }

  rep04ExperienciasGuia(): Promise<Rep04ExperienciaGuia[]> {
    return this.sb.select<Rep04ExperienciaGuia>('rep04_experiencias_guia');
  }

  rep06RutasMejorEvaluadas(): Promise<Rep06RutaMejorEvaluada[]> {
    return this.sb.select<Rep06RutaMejorEvaluada>('rep06_rutas_mejor_evaluadas');
  }
}

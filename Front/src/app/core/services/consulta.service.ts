import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

export interface Con01Horario {
  dia: number;
  apertura: string;
  cierre: string;
}

export interface Con01Ruta {
  id_ruta: number;
  nombre_ruta: string;
  posicion: number;
  dificultad: string;
  estado: string;
}

export interface Con01Evento {
  nombre: string;
  inicio: string;
  fin: string;
}

export interface Con01FichaHito {
  id_hito: number;
  nombre_hito: string;
  nombre_estado: string;
  nombre_municipio: string;
  nombre_parroquia: string;
  estado_operativo: string;
  estado_conservacion: string;
  libre_acceso: boolean;
  latitud: number;
  longitud: number;
  elevacion: number;
  altura_estructura: number | null;
  id_via: number;
  categorias: string[];
  horarios: Con01Horario[];
  rutas: Con01Ruta[];
  eventos: Con01Evento[];
}

export interface Con02RutaZona {
  id_ruta: number;
  nombre_ruta: string;
  tipo: string;
  nombre_estado: string;
  nombre_municipio: string;
  nivel_dificultad: string;
  duracion_estimada: number;
  estado_ruta: string;
  categorias: string;
}

export interface Con04EvaluacionRuta {
  codigo_resena: string;
  visitante: string;
  calificacion: number;
  seguridad: number;
  fecha_emision: string;
  opinion: string;
  promedio_calificacion: number;
  total_evaluaciones: number;
}

export interface Con05Recurso3dCercano {
  id_anclaje: number;
  id_recurso_3d: string;
  nombre_hito: string;
  distancia_m: number;
  radio_activacion: number;
  escala_visualizacion: number;
  activable: boolean;
}

export interface Con07ExperienciaVigente {
  titulo: string;
  vence: string;
  precio_total: number;
}

export interface Con07ResultadoCredencial {
  existe: boolean;
  valida: boolean;
  motivo: string;
  estado?: string;
  programada?: string;
  beneficiarios?: number;
  destino?: string;
  visitante?: {
    nombre: string;
    documento: string;
  };
  experiencias_vigentes?: Con07ExperienciaVigente[];
}

export interface Fva01SiguienteNivel {
  nivel: string;
  faltan_rutas: number;
  faltan_hitos: number;
  descuento: number;
}

export interface Fva01ProgresoVisitante {
  rutas_completadas: number;
  hitos_visitados: number;
  nivel_actual: string | null;
  descuento_actual: number;
  siguiente_nivel: Fva01SiguienteNivel | null;
  insignias: string[];
}

export interface RutaNombreResumen {
  id_ruta: number;
  nombre_ruta: string;
  tipo: string;
  nombre_estado: string;
  nombre_municipio: string;
  duracion_estimada: number;
  nivel_dificultad: string;
  estado_ruta: string;
}

export interface CredencialResumen {
  codigo_verificacion: string;
  estado_pase: string;
  visitante: string;
  destino: string;
}

export interface VisitanteNivelResumen {
  tipo_documento: 'cedula' | 'pasaporte';
  numero_documento: string;
  visitante: string;
  orden_nivel_actual: number | null;
  niveles_alcanzados: number;
  descuento_actual: number | null;
}

@Injectable({ providedIn: 'root' })
export class ConsultaService {
  private readonly sb = inject(SupabaseService);

  con01FichaHito(idHito: number): Promise<Con01FichaHito> {
    return this.sb.rpc<Con01FichaHito>('con01_ficha_hito', { p_id: idHito });
  }

  con02RutasPorZona(
    estado: string | null,
    municipio: string | null,
    categoria: string | null,
  ): Promise<Con02RutaZona[]> {
    return this.sb.rpc<Con02RutaZona[]>('con02_rutas_por_zona', {
      p_estado: estado || null,
      p_municipio: municipio || null,
      p_categoria: categoria || null,
    });
  }

  con04EvaluacionesRuta(idRuta: number): Promise<Con04EvaluacionRuta[]> {
    return this.sb.rpc<Con04EvaluacionRuta[]>('con04_evaluaciones_ruta', {
      p_ruta: idRuta,
    });
  }

  con05Recursos3dCercanos(
    lat: number,
    lon: number,
    radioM: number,
  ): Promise<Con05Recurso3dCercano[]> {
    return this.sb.rpc<Con05Recurso3dCercano[]>('con05_recursos_3d_cercanos', {
      p_lat: lat,
      p_lon: lon,
      p_radio_m: radioM,
    });
  }

  con07ValidarCredencial(codigo: string): Promise<Con07ResultadoCredencial> {
    return this.sb.rpc<Con07ResultadoCredencial>('con07_validar_credencial', {
      p_codigo: codigo,
    });
  }

  fva01ProgresoVisitante(
    tipo: 'cedula' | 'pasaporte',
    doc: string,
  ): Promise<Fva01ProgresoVisitante> {
    return this.sb.rpc<Fva01ProgresoVisitante>('fva01_progreso_visitante', {
      p_tipo: tipo,
      p_doc: doc,
    });
  }

  listarRutas(): Promise<RutaNombreResumen[]> {
    return this.sb.select<RutaNombreResumen>('v_rutas_nombre');
  }

  listarCredenciales(): Promise<CredencialResumen[]> {
    return this.sb.select<CredencialResumen>('v_credenciales');
  }

  listarVisitantes(): Promise<VisitanteNivelResumen[]> {
    return this.sb.select<VisitanteNivelResumen>('v_niveles_visitante');
  }
}

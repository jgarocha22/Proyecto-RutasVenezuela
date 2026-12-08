import { Injectable, inject } from '@angular/core';
import { SupabaseService } from './supabase';

// FVA-03 - Alertas por Ruta
// Autor: Luis Godoy

export type TipoDocumento = 'cedula' | 'pasaporte';

export interface RutaAlerta {
  id_ruta: number;
  nombre_ruta: string;
  nombre_estado: string;
  nombre_municipio: string;
  tipo_ruta: 'fija' | 'dinamica';
  seguida: boolean;
  fecha_suscripcion?: string | null;
}

export interface NotificacionRuta {
  id_notificacion: number;
  fecha_hora: string;
  mensaje: string;
  leida: boolean;
  numero_reporte: number;
  nivel_severidad: 'bajo' | 'medio' | 'critico';
  estado_operativo: string;
  estado_verificacion: string;
}

interface RutaDB {
  id_ruta: number;
  nombre_ruta: string;
  nombre_estado: string;
  nombre_municipio: string;
}

interface SuscripcionDB {
  id_ruta: number;
  fecha_suscripcion: string;
}

interface IncidenciaDB {
  nivel_severidad: 'bajo' | 'medio' | 'critico';
  estado_operativo: string;
  estado_verificacion: string;
}

interface NotificacionDB {
  id_notificacion: number;
  fecha_hora: string;
  mensaje: string;
  leida: boolean;
  numero_reporte: number;
  incidencia: IncidenciaDB | IncidenciaDB[] | null;
}

@Injectable({
  providedIn: 'root',
})
export class Fva03Service {

  private readonly supabaseService = inject(SupabaseService);

  private readonly db = this.supabaseService.client;

  // ==========================================
  // CONSULTAR RUTAS Y SUSCRIPCIONES
  // ==========================================

  async listarRutas(
    tipo: TipoDocumento,
    doc: string
  ): Promise<RutaAlerta[]> {

    const [fijas, dinamicas, sigue] = await Promise.all([

      this.db
        .from('ruta_fija')
        .select('*'),

      this.db
        .from('ruta_dinamica')
        .select('*')
        .eq('tipo_documento', tipo)
        .eq('numero_documento', doc),

      this.db
        .from('sigue')
        .select('*')
        .eq('tipo_documento', tipo)
        .eq('numero_documento', doc),

    ]);

    if (fijas.error) {
      throw new Error(fijas.error.message);
    }

    if (dinamicas.error) {
      throw new Error(dinamicas.error.message);
    }

    if (sigue.error) {
      throw new Error(sigue.error.message);
    }

    const rutasFijas = (fijas.data ?? []) as RutaDB[];

    const rutasDinamicas =
      (dinamicas.data ?? []) as RutaDB[];

    const listaSuscripciones =
      (sigue.data ?? []) as SuscripcionDB[];

    const suscripciones = new Map<string, string>(
      listaSuscripciones.map((s: SuscripcionDB) => [
        String(s.id_ruta),
        s.fecha_suscripcion,
      ])
    );

    const rutas: RutaAlerta[] = [

      ...rutasFijas.map((r: RutaDB) => ({
        id_ruta: r.id_ruta,
        nombre_ruta: r.nombre_ruta,
        nombre_estado: r.nombre_estado,
        nombre_municipio: r.nombre_municipio,
        tipo_ruta: 'fija' as const,
        seguida: suscripciones.has(String(r.id_ruta)),
        fecha_suscripcion:
          suscripciones.get(String(r.id_ruta)) ?? null,
      })),

      ...rutasDinamicas.map((r: RutaDB) => ({
        id_ruta: r.id_ruta,
        nombre_ruta: r.nombre_ruta,
        nombre_estado: r.nombre_estado,
        nombre_municipio: r.nombre_municipio,
        tipo_ruta: 'dinamica' as const,
        seguida: suscripciones.has(String(r.id_ruta)),
        fecha_suscripcion:
          suscripciones.get(String(r.id_ruta)) ?? null,
      })),

    ];

    return rutas.sort((a, b) =>
      a.nombre_ruta.localeCompare(b.nombre_ruta)
    );

  }

  // ==========================================
  // CONSULTAR NOTIFICACIONES
  // ==========================================

  async listarNotificaciones(
    tipo: TipoDocumento,
    doc: string
  ): Promise<NotificacionRuta[]> {

    const { data, error } = await this.db
      .from('notificacion')
      .select(`
        id_notificacion,
        fecha_hora,
        mensaje,
        leida,
        numero_reporte,
        incidencia (
          nivel_severidad,
          estado_operativo,
          estado_verificacion
        )
      `)
      .eq('tipo_documento', tipo)
      .eq('numero_documento', doc)
      .order('fecha_hora', { ascending: false });

    if (error) {
      throw new Error(error.message);
    }

    const lista = (data ?? []) as NotificacionDB[];

    return lista.map((n: NotificacionDB) => {

      const incidencia = Array.isArray(n.incidencia)
        ? n.incidencia[0]
        : n.incidencia;

      if (!incidencia) {
        throw new Error(
          'No se pudo consultar la incidencia asociada.'
        );
      }

      return {
        id_notificacion: n.id_notificacion,
        fecha_hora: n.fecha_hora,
        mensaje: n.mensaje,
        leida: n.leida,
        numero_reporte: n.numero_reporte,
        nivel_severidad: incidencia.nivel_severidad,
        estado_operativo: incidencia.estado_operativo,
        estado_verificacion: incidencia.estado_verificacion,
      };

    });

  }

  // ==========================================
  // SEGUIR UNA RUTA
  // ==========================================

  async seguirRuta(
    tipo: TipoDocumento,
    doc: string,
    idRuta: number
  ): Promise<void> {

    const { error } = await this.db
      .from('sigue')
      .insert({
        tipo_documento: tipo,
        numero_documento: doc,
        id_ruta: idRuta,
        fecha_suscripcion: new Date().toISOString(),
      });

    if (error) {
      throw new Error(error.message);
    }

  }

  // ==========================================
  // DEJAR DE SEGUIR UNA RUTA
  // ==========================================

  async dejarDeSeguir(
    tipo: TipoDocumento,
    doc: string,
    idRuta: number
  ): Promise<void> {

    const { data, error } = await this.db
      .from('sigue')
      .delete()
      .eq('tipo_documento', tipo)
      .eq('numero_documento', doc)
      .eq('id_ruta', idRuta)
      .select('id_ruta');

    if (error) {
      throw new Error(error.message);
    }

    if (!data?.length) {
      throw new Error(
        'No se encontró la suscripción o no tiene permisos.'
      );
    }

  }

  // ==========================================
  // MARCAR NOTIFICACION COMO LEIDA
  // ==========================================

  async marcarLeida(
    tipo: TipoDocumento,
    doc: string,
    idNotificacion: number
  ): Promise<void> {

    const { data, error } = await this.db
      .from('notificacion')
      .update({ leida: true })
      .eq('id_notificacion', idNotificacion)
      .eq('tipo_documento', tipo)
      .eq('numero_documento', doc)
      .select('id_notificacion');

    if (error) {
      throw new Error(error.message);
    }

    if (!data?.length) {
      throw new Error(
        'No se encontró la notificación o no tiene permisos.'
      );
    }

  }

  // ==========================================
  // MARCAR TODAS COMO LEIDAS
  // ==========================================

  async marcarTodasLeidas(
    tipo: TipoDocumento,
    doc: string
  ): Promise<void> {

    const { error } = await this.db
      .from('notificacion')
      .update({ leida: true })
      .eq('tipo_documento', tipo)
      .eq('numero_documento', doc)
      .eq('leida', false);

    if (error) {
      throw new Error(error.message);
    }

  }

}

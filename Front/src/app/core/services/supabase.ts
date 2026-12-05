import { Injectable } from '@angular/core';
import { createClient } from '@supabase/supabase-js';
import { environment } from '../../../environments/environment';

@Injectable({ providedIn: 'root' })
export class SupabaseService {
  readonly client = createClient(environment.supabaseUrl, environment.supabaseAnonKey, {
    db: { schema: 'rutas' },
    auth: { persistSession: false },
  });

  async select<T = any>(vista: string, columnas = '*'): Promise<T[]> {
    const { data, error } = await this.client.from(vista).select(columnas);
    if (error) throw new Error(error.message);
    return (data ?? []) as T[];
  }

  async rpc<T = any>(funcion: string, params: Record<string, unknown> = {}): Promise<T> {
    const { data, error } = await this.client.rpc(funcion, params);
    if (error) throw new Error(error.message);
    return data as T;
  }
}
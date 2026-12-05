import { Component, signal, inject } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import { SupabaseService } from './core/services/supabase';

@Component({
  imports: [RouterOutlet],
  selector: 'app-root',
  styleUrl: './app.scss',
  templateUrl: './app.html',
})
export class App {
  protected readonly title = signal('Front');

   private sb = inject(SupabaseService);

   constructor() {
      this.sb.select('v_hitos')
      .then(d => console.log('SI Conectado. Hitos:', d))
      .catch(e => console.error('NOPE Error:', e.message));
   }
}

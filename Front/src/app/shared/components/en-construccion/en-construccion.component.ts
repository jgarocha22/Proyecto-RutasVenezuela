import { Component, input } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { RouterLink } from '@angular/router';

@Component({
  selector: 'app-en-construccion',
  imports: [MatButtonModule, MatIconModule, RouterLink],
  template: `
    <div class="page-container">
      <div class="surface-card placeholder-card">
        <div class="placeholder-icon">
          <mat-icon>construction</mat-icon>
        </div>
        <h1>{{ title() }}</h1>
        <p>{{ description() }}</p>
        <span class="stage-chip">{{ stage() }}</span>
        <div>
          <a mat-flat-button color="primary" routerLink="/inicio">
            <mat-icon>arrow_back</mat-icon>
            Volver al inicio
          </a>
        </div>
      </div>
    </div>
  `,
  styles: [
    `
      .placeholder-card {
        max-width: 560px;
        margin: 24px auto;
        text-align: center;
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 14px;
        padding: 36px 24px;
      }

      .placeholder-icon {
        width: 56px;
        height: 56px;
        border-radius: 16px;
        background: var(--rv-primary-soft);
        color: var(--rv-primary);
        display: grid;
        place-items: center;

        mat-icon {
          font-size: 30px;
          width: 30px;
          height: 30px;
        }
      }

      h1 {
        margin: 0;
        font-size: 1.35rem;
        font-weight: 600;
      }

      p {
        margin: 0;
        color: var(--rv-muted);
        line-height: 1.5;
      }

      .stage-chip {
        padding: 4px 12px;
        border-radius: 999px;
        background: #f1f5f9;
        color: var(--rv-muted);
        font-size: 0.82rem;
        font-weight: 600;
      }
    `,
  ],
})
export class EnConstruccionComponent {
  readonly title = input<string>('Módulo pendiente');
  readonly stage = input<string>('Próxima etapa');
  readonly description = input<string>(
    'Esta ruta ya está configurada con carga perezosa (lazy-loading) y se implementará en su etapa correspondiente.',
  );
}

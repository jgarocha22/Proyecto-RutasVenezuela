import { Component, OnInit, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatChipsModule } from '@angular/material/chips';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import {
  ConsultaService,
  Fva01ProgresoVisitante,
  VisitanteNivelResumen,
} from '../../core/services/consulta.service';
import { NotificationService } from '../../core/services/notification.service';

@Component({
  selector: 'app-fva01-progreso-visitante',
  imports: [
    ReactiveFormsModule,
    MatButtonModule,
    MatIconModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatChipsModule,
    MatProgressBarModule,
  ],
  template: `
    <div class="page-container">
      <div class="page-header">
        <div class="page-header__titles">
          <h1 class="page-title">FVA-01 · Progreso y Niveles del Visitante</h1>
          <p class="page-subtitle">
            Consulta rutas completadas, hitos visitados, nivel actual, descuento e insignias
            (fva01_progreso_visitante).
          </p>
        </div>
      </div>

      <form [formGroup]="form" (ngSubmit)="consultar()" class="surface-card search-bar">
        @if (visitantes().length > 0) {
          <mat-form-field appearance="outline" subscriptSizing="dynamic" class="preset-field">
            <mat-label>Visitantes registrados (atajo)</mat-label>
            <mat-select (selectionChange)="seleccionarVisitante($event.value)">
              @for (v of visitantes(); track v.tipo_documento + v.numero_documento) {
                <mat-option [value]="v">
                  {{ v.visitante }} ({{ v.tipo_documento }} · {{ v.numero_documento }})
                </mat-option>
              }
            </mat-select>
          </mat-form-field>
        }

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Tipo documento</mat-label>
          <mat-select formControlName="tipo">
            <mat-option value="cedula">Cédula</mat-option>
            <mat-option value="pasaporte">Pasaporte</mat-option>
          </mat-select>
        </mat-form-field>

        <mat-form-field appearance="outline" subscriptSizing="dynamic">
          <mat-label>Número de documento</mat-label>
          <input matInput formControlName="doc" placeholder="Ej. 12345678" />
          @if (form.controls.doc.hasError('required')) {
            <mat-error>El documento es obligatorio</mat-error>
          }
        </mat-form-field>

        <button mat-flat-button color="primary" type="submit" [disabled]="loading()">
          <mat-icon>military_tech</mat-icon>
          Consultar progreso
        </button>
      </form>

      @if (loading()) {
        <mat-progress-bar mode="indeterminate" />
      }

      @if (progreso(); as p) {
        <div class="kpi-grid">
          <div class="surface-card kpi-card">
            <span class="kpi-label">Nivel actual</span>
            <span class="kpi-value">{{ p.nivel_actual ?? 'Sin nivel aún' }}</span>
          </div>
          <div class="surface-card kpi-card">
            <span class="kpi-label">Descuento actual</span>
            <span class="kpi-value">{{ p.descuento_actual }} %</span>
          </div>
          <div class="surface-card kpi-card">
            <span class="kpi-label">Rutas completadas</span>
            <span class="kpi-value">{{ p.rutas_completadas }}</span>
          </div>
          <div class="surface-card kpi-card">
            <span class="kpi-label">Hitos visitados</span>
            <span class="kpi-value">{{ p.hitos_visitados }}</span>
          </div>
        </div>

        <div class="cards-two">
          <div class="surface-card">
            <h3 class="card-title">Siguiente nivel</h3>
            @if (p.siguiente_nivel; as sig) {
              <p class="next-level-name">{{ sig.nivel }} ({{ sig.descuento }} % desc.)</p>
              <div class="next-metrics">
                <span>Faltan <strong>{{ sig.faltan_rutas }}</strong> ruta(s)</span>
                <span>Faltan <strong>{{ sig.faltan_hitos }}</strong> hito(s)</span>
              </div>
            } @else {
              <p class="muted">¡El visitante ya alcanzó el nivel máximo disponible!</p>
            }
          </div>

          <div class="surface-card">
            <h3 class="card-title">Insignias obtenidas (Colecciones)</h3>
            @if (p.insignias.length === 0) {
              <p class="muted">Aún no ha completado colecciones.</p>
            } @else {
              <mat-chip-set>
                @for (ins of p.insignias; track ins) {
                  <mat-chip>{{ ins }}</mat-chip>
                }
              </mat-chip-set>
            }
          </div>
        </div>
      }
    </div>
  `,
  styles: [
    `
      .search-bar {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        gap: 14px;
        padding: 16px;
      }

      .preset-field {
        min-width: 260px;
        flex: 1.4;
      }

      .search-bar mat-form-field:not(.preset-field) {
        min-width: 170px;
        flex: 1;
      }

      .kpi-grid {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
        gap: 14px;
      }

      .kpi-card {
        display: flex;
        flex-direction: column;
        gap: 4px;
        padding: 16px 20px;
      }

      .kpi-label {
        font-size: 0.82rem;
        font-weight: 500;
        color: var(--rv-muted);
      }

      .kpi-value {
        font-size: 1.4rem;
        font-weight: 700;
        color: var(--rv-text);
      }

      .cards-two {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
        gap: 16px;
      }

      .card-title {
        margin: 0 0 10px;
        font-size: 1.02rem;
        font-weight: 600;
      }

      .next-level-name {
        margin: 0 0 8px;
        font-size: 1.15rem;
        font-weight: 700;
        color: var(--rv-primary);
      }

      .next-metrics {
        display: flex;
        gap: 18px;
        font-size: 0.92rem;
      }

      .muted {
        margin: 0;
        color: var(--rv-muted);
      }
    `,
  ],
})
export class Fva01ProgresoVisitanteComponent implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly consultaService = inject(ConsultaService);
  private readonly notify = inject(NotificationService);

  readonly loading = signal(false);
  readonly visitantes = signal<VisitanteNivelResumen[]>([]);
  readonly progreso = signal<Fva01ProgresoVisitante | null>(null);

  readonly form = this.fb.group({
    tipo: ['cedula' as 'cedula' | 'pasaporte', [Validators.required]],
    doc: ['', [Validators.required]],
  });

  ngOnInit(): void {
    this.cargarVisitantes();
  }

  private async cargarVisitantes(): Promise<void> {
    try {
      const lista = await this.consultaService.listarVisitantes();
      this.visitantes.set(lista);
      if (lista.length > 0) {
        this.seleccionarVisitante(lista[0]);
      }
    } catch {
      // Silencioso: el usuario puede ingresar el documento manualmente.
    }
  }

  seleccionarVisitante(v: VisitanteNivelResumen): void {
    this.form.patchValue({
      tipo: v.tipo_documento,
      doc: v.numero_documento,
    });
  }

  async consultar(): Promise<void> {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const v = this.form.getRawValue();
    const tipo = (v.tipo ?? 'cedula') as 'cedula' | 'pasaporte';
    const doc = String(v.doc ?? '').trim();

    this.loading.set(true);
    try {
      const res = await this.consultaService.fva01ProgresoVisitante(tipo, doc);
      this.progreso.set(res);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }
}

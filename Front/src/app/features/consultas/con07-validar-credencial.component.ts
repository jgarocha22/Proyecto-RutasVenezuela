import { DatePipe } from '@angular/common';
import { Component, OnInit, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import {
  Con07ExperienciaVigente,
  Con07ResultadoCredencial,
  ConsultaService,
  CredencialResumen,
} from '../../core/services/consulta.service';
import { NotificationService } from '../../core/services/notification.service';
import {
  DataTableComponent,
  TableColumn,
} from '../../shared/components/data-table/data-table.component';

@Component({
  selector: 'app-con07-validar-credencial',
  imports: [
    DatePipe,
    ReactiveFormsModule,
    MatButtonModule,
    MatIconModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatProgressBarModule,
    DataTableComponent,
  ],
  template: `
    <div class="page-container">
      <div class="page-header">
        <div class="page-header__titles">
          <h1 class="page-title">CON-07 · Validar Credencial</h1>
          <p class="page-subtitle">
            Verifica la validez de un código de credencial y lista las experiencias vigentes del
            destino (con07_validar_credencial).
          </p>
        </div>
      </div>

      <form [formGroup]="form" (ngSubmit)="validar()" class="surface-card search-bar">
        <mat-form-field appearance="outline" subscriptSizing="dynamic" class="code-field">
          <mat-label>Código de verificación</mat-label>
          <input matInput formControlName="codigo" placeholder="Ej. RV-8F3K-2291" />
          @if (form.controls.codigo.hasError('required')) {
            <mat-error>Ingresa un código de verificación</mat-error>
          }
        </mat-form-field>

        @if (credenciales().length > 0) {
          <mat-form-field appearance="outline" subscriptSizing="dynamic" class="preset-field">
            <mat-label>Códigos existentes (atajo)</mat-label>
            <mat-select (selectionChange)="form.controls.codigo.setValue($event.value)">
              @for (c of credenciales(); track c.codigo_verificacion) {
                <mat-option [value]="c.codigo_verificacion">
                  {{ c.codigo_verificacion }} · {{ c.visitante }} ({{ c.estado_pase }})
                </mat-option>
              }
            </mat-select>
          </mat-form-field>
        }

        <button mat-flat-button color="primary" type="submit" [disabled]="loading()">
          <mat-icon>qr_code_scanner</mat-icon>
          Validar credencial
        </button>
      </form>

      @if (loading()) {
        <mat-progress-bar mode="indeterminate" />
      }

      @if (resultado(); as res) {
        <div
          class="surface-card result-banner"
          [class.result-banner--valid]="res.valida"
          [class.result-banner--invalid]="!res.valida"
        >
          <mat-icon>{{ res.valida ? 'verified' : 'cancel' }}</mat-icon>
          <div>
            <h3>{{ res.valida ? 'Credencial válida' : 'Credencial no válida' }}</h3>
            <p>{{ res.motivo }}</p>
          </div>
        </div>

        @if (res.existe) {
          <div class="surface-card details-grid">
            <div>
              <span class="detail-label">Estado del pase</span>
              <span class="detail-val">{{ res.estado }}</span>
            </div>
            <div>
              <span class="detail-label">Visitante</span>
              <span class="detail-val">
                {{ res.visitante?.nombre }} ({{ res.visitante?.documento }})
              </span>
            </div>
            <div>
              <span class="detail-label">Destino</span>
              <span class="detail-val">{{ res.destino }}</span>
            </div>
            <div>
              <span class="detail-label">Beneficiarios</span>
              <span class="detail-val">{{ res.beneficiarios }}</span>
            </div>
            <div>
              <span class="detail-label">Fecha programada</span>
              <span class="detail-val">
                {{ res.programada ? (res.programada | date: 'dd/MM/yyyy HH:mm') : '—' }}
              </span>
            </div>
          </div>

          <section class="sub-section">
            <h3>Experiencias vigentes del destino</h3>
            <app-data-table
              [data]="res.experiencias_vigentes ?? []"
              [columns]="expCols"
              [showActions]="false"
              [pageSize]="5"
              emptyMessage="No hay experiencias activas vigentes para este destino."
            />
          </section>
        }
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

      .code-field {
        flex: 1;
        min-width: 220px;
      }

      .preset-field {
        flex: 1.2;
        min-width: 240px;
      }

      .result-banner {
        display: flex;
        align-items: center;
        gap: 14px;

        mat-icon {
          font-size: 32px;
          width: 32px;
          height: 32px;
        }

        h3 {
          margin: 0;
          font-size: 1.05rem;
          font-weight: 700;
        }

        p {
          margin: 2px 0 0;
          font-size: 0.92rem;
        }

        &--valid {
          background: var(--rv-success-soft);
          border-color: #86efac;
          color: var(--rv-success);
        }

        &--invalid {
          background: var(--rv-danger-soft);
          border-color: #fca5a5;
          color: var(--rv-danger);
        }
      }

      .details-grid {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(210px, 1fr));
        gap: 16px;
      }

      .detail-label {
        display: block;
        font-size: 0.78rem;
        font-weight: 600;
        text-transform: uppercase;
        color: var(--rv-muted);
        margin-bottom: 4px;
      }

      .detail-val {
        font-size: 0.95rem;
        font-weight: 500;
        color: var(--rv-text);
      }

      .sub-section {
        display: flex;
        flex-direction: column;
        gap: 10px;

        h3 {
          margin: 0;
          font-size: 1.05rem;
          font-weight: 600;
        }
      }
    `,
  ],
})
export class Con07ValidarCredencialComponent implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly consultaService = inject(ConsultaService);
  private readonly notify = inject(NotificationService);

  readonly loading = signal(false);
  readonly credenciales = signal<CredencialResumen[]>([]);
  readonly resultado = signal<Con07ResultadoCredencial | null>(null);

  readonly form = this.fb.group({
    codigo: ['', [Validators.required]],
  });

  readonly expCols: TableColumn<Con07ExperienciaVigente>[] = [
    { key: 'titulo', label: 'Experiencia' },
    { key: 'vence', label: 'Vence', type: 'date' },
    { key: 'precio_total', label: 'Precio', type: 'currency', align: 'right' },
  ];

  ngOnInit(): void {
    this.cargarCredenciales();
  }

  private async cargarCredenciales(): Promise<void> {
    try {
      const lista = await this.consultaService.listarCredenciales();
      this.credenciales.set(lista);
    } catch {
      // Silencioso: si no hay credenciales o falla, el usuario igual puede escribir el código manualmente.
    }
  }

  async validar(): Promise<void> {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const codigo = String(this.form.controls.codigo.value ?? '').trim();
    this.loading.set(true);
    try {
      const res = await this.consultaService.con07ValidarCredencial(codigo);
      this.resultado.set(res);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loading.set(false);
    }
  }
}

import { Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatDatepickerModule } from '@angular/material/datepicker';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { MatSelectModule } from '@angular/material/select';
import { EventoService, EventoVista } from '../../core/services/evento.service';
import { HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';

export interface EventoDialogData {
  mode: 'create' | 'edit';
  evento?: EventoVista;
  hitos: HitoVista[];
}

function parseIsoDate(value: string): Date {
  const [y, m, d] = value.split('-').map(Number);
  return new Date(y, m - 1, d);
}

function toIsoDate(date: Date): string {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

@Component({
  selector: 'app-evento-dialog',
  imports: [
    ReactiveFormsModule,
    MatDialogModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatDatepickerModule,
    MatButtonModule,
    MatIconModule,
    MatProgressSpinnerModule,
  ],
  template: `
    <h2 mat-dialog-title>
      {{ data.mode === 'create' ? 'Nuevo evento temporal' : 'Editar evento temporal' }}
    </h2>

    <form [formGroup]="form" (ngSubmit)="guardar()">
      <mat-dialog-content class="dialog-form">
        <mat-form-field appearance="outline">
          <mat-label>Nombre del evento</mat-label>
          <input matInput formControlName="nombre" placeholder="Ej. Festival de la montaña" />
          @if (form.controls.nombre.hasError('required')) {
            <mat-error>El nombre es obligatorio</mat-error>
          }
        </mat-form-field>

        <mat-form-field appearance="outline">
          <mat-label>Hito asociado</mat-label>
          <mat-select formControlName="id_hito">
            @for (h of data.hitos; track h.id_hito) {
              <mat-option [value]="h.id_hito">
                {{ h.nombre_hito }} ({{ h.nombre_estado }})
              </mat-option>
            }
          </mat-select>
          @if (data.mode === 'edit') {
            <mat-hint>fn_actualizar_evento no modifica el hito asociado.</mat-hint>
          }
          @if (form.controls.id_hito.hasError('required')) {
            <mat-error>Selecciona un hito</mat-error>
          }
        </mat-form-field>

        <div class="dates-grid">
          <mat-form-field appearance="outline">
            <mat-label>Fecha de inicio</mat-label>
            <input matInput [matDatepicker]="pickerInicio" formControlName="fecha_inicio" />
            <mat-datepicker-toggle matIconSuffix [for]="pickerInicio" />
            <mat-datepicker #pickerInicio />
            @if (form.controls.fecha_inicio.hasError('required')) {
              <mat-error>La fecha de inicio es obligatoria</mat-error>
            }
          </mat-form-field>

          <mat-form-field appearance="outline">
            <mat-label>Fecha de fin</mat-label>
            <input matInput [matDatepicker]="pickerFin" formControlName="fecha_fin" />
            <mat-datepicker-toggle matIconSuffix [for]="pickerFin" />
            <mat-datepicker #pickerFin />
            @if (form.controls.fecha_fin.hasError('required')) {
              <mat-error>La fecha de fin es obligatoria</mat-error>
            }
          </mat-form-field>
        </div>
      </mat-dialog-content>

      <mat-dialog-actions align="end">
        <button mat-button type="button" [disabled]="saving()" (click)="dialogRef.close(false)">
          Cancelar
        </button>
        <button mat-flat-button color="primary" type="submit" [disabled]="saving()">
          @if (saving()) {
            <mat-spinner diameter="18" />
          } @else {
            <mat-icon>save</mat-icon>
          }
          <span>{{ data.mode === 'create' ? 'Crear evento' : 'Guardar cambios' }}</span>
        </button>
      </mat-dialog-actions>
    </form>
  `,
  styles: [
    `
      .dialog-form {
        display: flex;
        flex-direction: column;
        gap: 14px;
        min-width: 420px;
        padding-top: 8px;
      }

      .dates-grid {
        display: grid;
        grid-template-columns: repeat(2, minmax(0, 1fr));
        gap: 12px;
      }

      mat-dialog-actions button {
        display: inline-flex;
        align-items: center;
        gap: 6px;
      }

      @media (max-width: 520px) {
        .dialog-form {
          min-width: 0;
        }

        .dates-grid {
          grid-template-columns: 1fr;
        }
      }
    `,
  ],
})
export class EventoDialogComponent {
  private readonly fb = inject(FormBuilder);
  private readonly eventoService = inject(EventoService);
  private readonly notify = inject(NotificationService);
  readonly dialogRef = inject(MatDialogRef<EventoDialogComponent, boolean>);
  readonly data = inject<EventoDialogData>(MAT_DIALOG_DATA);

  readonly saving = signal(false);

  readonly form = this.fb.group({
    nombre: [this.data.evento?.nombre ?? '', [Validators.required]],
    id_hito: [
      { value: this.data.evento?.id_hito ?? (null as number | null), disabled: this.data.mode === 'edit' },
      [Validators.required],
    ],
    fecha_inicio: [
      this.data.evento?.fecha_inicio ? parseIsoDate(this.data.evento.fecha_inicio) : (null as Date | null),
      [Validators.required],
    ],
    fecha_fin: [
      this.data.evento?.fecha_fin ? parseIsoDate(this.data.evento.fecha_fin) : (null as Date | null),
      [Validators.required],
    ],
  });

  async guardar(): Promise<void> {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const v = this.form.getRawValue();
    if (!v.fecha_inicio || !v.fecha_fin) return;

    const inicio = toIsoDate(v.fecha_inicio);
    const fin = toIsoDate(v.fecha_fin);
    const nombre = String(v.nombre ?? '').trim();

    this.saving.set(true);
    try {
      if (this.data.mode === 'create') {
        await this.eventoService.crear(nombre, inicio, fin, Number(v.id_hito));
        this.notify.success('Evento temporal creado correctamente.');
      } else if (this.data.evento) {
        await this.eventoService.actualizar(this.data.evento.id_evento, nombre, inicio, fin);
        this.notify.success('Evento temporal actualizado correctamente.');
      }
      this.dialogRef.close(true);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.saving.set(false);
    }
  }
}

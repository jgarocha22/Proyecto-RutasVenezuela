import { Component, computed, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatAutocompleteModule } from '@angular/material/autocomplete';
import { MatButtonModule } from '@angular/material/button';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { toSignal } from '@angular/core/rxjs-interop';
import { NotificationService } from '../../core/services/notification.service';
import { Territorio, TerritorioService } from '../../core/services/territorio.service';

export interface TerritorioDialogData {
  mode: 'create' | 'edit';
  registro?: Territorio;
  existentes: Territorio[];
}

@Component({
  selector: 'app-territorio-dialog',
  imports: [
    ReactiveFormsModule,
    MatDialogModule,
    MatFormFieldModule,
    MatInputModule,
    MatAutocompleteModule,
    MatButtonModule,
    MatIconModule,
    MatProgressSpinnerModule,
  ],
  template: `
    <h2 mat-dialog-title>
      {{ data.mode === 'create' ? 'Registrar división territorial' : 'Editar parroquia' }}
    </h2>

    <form [formGroup]="form" (ngSubmit)="guardar()">
      <mat-dialog-content class="dialog-form">
        @if (data.mode === 'edit') {
          <p class="dialog-note">
            Nota: La edición elimina la parroquia anterior y crea la nueva en la base de datos.
          </p>
        }

        <mat-form-field appearance="outline">
          <mat-label>Estado</mat-label>
          <input
            matInput
            formControlName="nombre_estado"
            placeholder="Ej. Mérida"
            [matAutocomplete]="autoEstado"
          />
          <mat-autocomplete #autoEstado="matAutocomplete">
            @for (est of estadosFiltrados(); track est) {
              <mat-option [value]="est">{{ est }}</mat-option>
            }
          </mat-autocomplete>
          @if (form.controls.nombre_estado.hasError('required')) {
            <mat-error>El estado es obligatorio</mat-error>
          }
        </mat-form-field>

        <mat-form-field appearance="outline">
          <mat-label>Municipio</mat-label>
          <input
            matInput
            formControlName="nombre_municipio"
            placeholder="Ej. Libertador"
            [matAutocomplete]="autoMunicipio"
          />
          <mat-autocomplete #autoMunicipio="matAutocomplete">
            @for (mun of municipiosFiltrados(); track mun) {
              <mat-option [value]="mun">{{ mun }}</mat-option>
            }
          </mat-autocomplete>
          @if (form.controls.nombre_municipio.hasError('required')) {
            <mat-error>El municipio es obligatorio</mat-error>
          }
        </mat-form-field>

        <mat-form-field appearance="outline">
          <mat-label>Parroquia</mat-label>
          <input matInput formControlName="nombre_parroquia" placeholder="Ej. El Sagrario" />
          @if (form.controls.nombre_parroquia.hasError('required')) {
            <mat-error>La parroquia es obligatoria</mat-error>
          }
        </mat-form-field>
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
          <span>{{ data.mode === 'create' ? 'Crear' : 'Guardar cambios' }}</span>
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
        min-width: 360px;
        padding-top: 8px;
      }

      .dialog-note {
        margin: 0;
        padding: 10px 12px;
        border-radius: 8px;
        background: var(--rv-primary-soft);
        color: var(--rv-primary);
        font-size: 0.84rem;
        line-height: 1.4;
      }

      mat-dialog-actions button {
        display: inline-flex;
        align-items: center;
        gap: 6px;
      }

      @media (max-width: 480px) {
        .dialog-form {
          min-width: 0;
        }
      }
    `,
  ],
})
export class TerritorioDialogComponent {
  private readonly fb = inject(FormBuilder);
  private readonly territorioService = inject(TerritorioService);
  private readonly notify = inject(NotificationService);
  readonly dialogRef = inject(MatDialogRef<TerritorioDialogComponent, boolean>);
  readonly data = inject<TerritorioDialogData>(MAT_DIALOG_DATA);

  readonly saving = signal(false);

  readonly form = this.fb.nonNullable.group({
    nombre_estado: [this.data.registro?.nombre_estado ?? '', [Validators.required]],
    nombre_municipio: [this.data.registro?.nombre_municipio ?? '', [Validators.required]],
    nombre_parroquia: [this.data.registro?.nombre_parroquia ?? '', [Validators.required]],
  });

  private readonly estadoTexto = toSignal(this.form.controls.nombre_estado.valueChanges, {
    initialValue: this.form.controls.nombre_estado.value,
  });

  private readonly municipioTexto = toSignal(this.form.controls.nombre_municipio.valueChanges, {
    initialValue: this.form.controls.nombre_municipio.value,
  });

  readonly estadosFiltrados = computed(() => {
    const q = (this.estadoTexto() ?? '').trim().toLowerCase();
    const unicos = Array.from(new Set(this.data.existentes.map((t) => t.nombre_estado))).sort();
    return q ? unicos.filter((e) => e.toLowerCase().includes(q)) : unicos;
  });

  readonly municipiosFiltrados = computed(() => {
    const est = (this.estadoTexto() ?? '').trim().toLowerCase();
    const q = (this.municipioTexto() ?? '').trim().toLowerCase();
    const filtrados = this.data.existentes
      .filter((t) => !est || t.nombre_estado.toLowerCase() === est)
      .map((t) => t.nombre_municipio);
    const unicos = Array.from(new Set(filtrados)).sort();
    return q ? unicos.filter((m) => m.toLowerCase().includes(q)) : unicos;
  });

  async guardar(): Promise<void> {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const raw = this.form.getRawValue();
    const nuevo: Territorio = {
      nombre_estado: raw.nombre_estado.trim(),
      nombre_municipio: raw.nombre_municipio.trim(),
      nombre_parroquia: raw.nombre_parroquia.trim(),
    };

    this.saving.set(true);
    try {
      if (this.data.mode === 'create') {
        await this.territorioService.crear(
          nuevo.nombre_estado,
          nuevo.nombre_municipio,
          nuevo.nombre_parroquia,
        );
        this.notify.success('Parroquia registrada correctamente.');
      } else if (this.data.registro) {
        await this.territorioService.actualizar(this.data.registro, nuevo);
        this.notify.success('Parroquia actualizada correctamente.');
      }
      this.dialogRef.close(true);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.saving.set(false);
    }
  }
}

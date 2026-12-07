import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { FormArray, FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatDividerModule } from '@angular/material/divider';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { MatSelectModule } from '@angular/material/select';
import { Categoria } from '../../core/services/categoria.service';
import {
  Conservacion,
  EstadoHito,
  HitoHorario,
  HitoPayload,
  HitoService,
  HitoVista,
} from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';
import { Territorio } from '../../core/services/territorio.service';
import { Via } from '../../core/services/via.service';

export interface HitoDialogData {
  mode: 'create' | 'edit';
  hito?: HitoVista;
  territorios: Territorio[];
  categorias: Categoria[];
  vias: Via[];
}

export const ESTADOS_HITO: { value: EstadoHito; label: string }[] = [
  { value: 'disponible', label: 'Disponible' },
  { value: 'en_restauracion', label: 'En restauración' },
  { value: 'clausurado_temporalmente', label: 'Clausurado temporalmente' },
  { value: 'cerrado_permanentemente', label: 'Cerrado permanentemente' },
];

export const ESTADOS_CONSERVACION: { value: Conservacion; label: string }[] = [
  { value: 'bueno', label: 'Bueno' },
  { value: 'regular', label: 'Regular' },
  { value: 'deteriorado', label: 'Deteriorado' },
  { value: 'critico', label: 'Crítico' },
];

export const DIAS_SEMANA: { value: number; label: string }[] = [
  { value: 1, label: 'Lunes' },
  { value: 2, label: 'Martes' },
  { value: 3, label: 'Miércoles' },
  { value: 4, label: 'Jueves' },
  { value: 5, label: 'Viernes' },
  { value: 6, label: 'Sábado' },
  { value: 7, label: 'Domingo' },
];

@Component({
  selector: 'app-hito-dialog',
  imports: [
    ReactiveFormsModule,
    MatDialogModule,
    MatFormFieldModule,
    MatInputModule,
    MatSelectModule,
    MatCheckboxModule,
    MatButtonModule,
    MatIconModule,
    MatDividerModule,
    MatProgressSpinnerModule,
  ],
  templateUrl: './hito-dialog.component.html',
  styleUrl: './hito-dialog.component.scss',
})
export class HitoDialogComponent implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly hitoService = inject(HitoService);
  private readonly notify = inject(NotificationService);
  readonly dialogRef = inject(MatDialogRef<HitoDialogComponent, boolean>);
  readonly data = inject<HitoDialogData>(MAT_DIALOG_DATA);

  readonly estadosHito = ESTADOS_HITO;
  readonly estadosConservacion = ESTADOS_CONSERVACION;
  readonly diasSemana = DIAS_SEMANA;

  readonly loadingDetalle = signal(false);
  readonly saving = signal(false);

  readonly form = this.fb.group({
    nombre_hito: [this.data.hito?.nombre_hito ?? '', [Validators.required]],
    nombre_estado: [this.data.hito?.nombre_estado ?? '', [Validators.required]],
    nombre_municipio: [this.data.hito?.nombre_municipio ?? '', [Validators.required]],
    nombre_parroquia: [this.data.hito?.nombre_parroquia ?? '', [Validators.required]],
    id_via: [this.data.hito?.id_via ?? (null as number | null), [Validators.required]],
    estado_operativo: [
      (this.data.hito?.estado_operativo ?? 'disponible') as EstadoHito,
      [Validators.required],
    ],
    estado_conservacion: [
      (this.data.hito?.estado_conservacion ?? 'bueno') as Conservacion,
      [Validators.required],
    ],
    libre_acceso: [this.data.hito?.libre_acceso ?? true],
    latitud: [this.data.hito?.latitud ?? (null as number | null), [Validators.required]],
    longitud: [this.data.hito?.longitud ?? (null as number | null), [Validators.required]],
    elevacion: [this.data.hito?.elevacion ?? (null as number | null), [Validators.required]],
    altura_estructura: [this.data.hito?.altura_estructura ?? (null as number | null)],
    categorias: [[] as number[]],
    horarios: this.fb.array<FormGroup>([]),
  });

  private readonly estadoSeleccionado = toSignal(this.form.controls.nombre_estado.valueChanges, {
    initialValue: this.form.controls.nombre_estado.value,
  });

  private readonly municipioSeleccionado = toSignal(
    this.form.controls.nombre_municipio.valueChanges,
    {
      initialValue: this.form.controls.nombre_municipio.value,
    },
  );

  readonly estados = computed(() =>
    Array.from(new Set(this.data.territorios.map((t) => t.nombre_estado))).sort(),
  );

  readonly municipios = computed(() => {
    const est = this.estadoSeleccionado();
    if (!est) return [];
    return Array.from(
      new Set(
        this.data.territorios
          .filter((t) => t.nombre_estado === est)
          .map((t) => t.nombre_municipio),
      ),
    ).sort();
  });

  readonly parroquias = computed(() => {
    const est = this.estadoSeleccionado();
    const mun = this.municipioSeleccionado();
    if (!est || !mun) return [];
    return Array.from(
      new Set(
        this.data.territorios
          .filter((t) => t.nombre_estado === est && t.nombre_municipio === mun)
          .map((t) => t.nombre_parroquia),
      ),
    ).sort();
  });

  readonly viasFiltradas = computed(() => {
    const est = this.estadoSeleccionado();
    const mun = this.municipioSeleccionado();
    if (est && mun) {
      const locales = this.data.vias.filter(
        (v) => v.nombre_estado === est && v.nombre_municipio === mun,
      );
      if (locales.length > 0) {
        return { lista: locales, soloLocales: true };
      }
    }
    return { lista: this.data.vias, soloLocales: false };
  });

  get horariosArray(): FormArray<FormGroup> {
    return this.form.controls.horarios;
  }

  ngOnInit(): void {
    if (this.data.mode === 'edit' && this.data.hito) {
      this.cargarDetalleEdicion(this.data.hito.id_hito);
    }
  }

  onEstadoChange(estado: string): void {
    const munActual = this.form.controls.nombre_municipio.value;
    const existeMun = this.data.territorios.some(
      (t) => t.nombre_estado === estado && t.nombre_municipio === munActual,
    );
    if (!existeMun) {
      this.form.controls.nombre_municipio.setValue('');
      this.form.controls.nombre_parroquia.setValue('');
    }
  }

  onMunicipioChange(municipio: string): void {
    const estado = this.form.controls.nombre_estado.value;
    const parActual = this.form.controls.nombre_parroquia.value;
    const existePar = this.data.territorios.some(
      (t) =>
        t.nombre_estado === estado &&
        t.nombre_municipio === municipio &&
        t.nombre_parroquia === parActual,
    );
    if (!existePar) {
      this.form.controls.nombre_parroquia.setValue('');
    }
  }

  agregarHorario(inicial?: HitoHorario): void {
    const diaSugerido = inicial?.dia ?? ((this.horariosArray.length % 7) + 1);
    const group = this.fb.group({
      dia: [diaSugerido, [Validators.required]],
      hora_apertura: [inicial?.hora_apertura ?? '08:00', [Validators.required]],
      hora_cierre: [inicial?.hora_cierre ?? '17:00', [Validators.required]],
    });
    this.horariosArray.push(group);
  }

  eliminarHorario(index: number): void {
    this.horariosArray.removeAt(index);
  }

  private async cargarDetalleEdicion(idHito: number): Promise<void> {
    this.loadingDetalle.set(true);
    try {
      const detalle = await this.hitoService.obtenerDetalleEdicion(idHito);
      this.form.controls.categorias.setValue(detalle.categoriasIds);
      this.horariosArray.clear();
      for (const h of detalle.horarios) {
        this.agregarHorario(h);
      }
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.loadingDetalle.set(false);
    }
  }

  async guardar(): Promise<void> {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const v = this.form.getRawValue();
    const alturaRaw = v.altura_estructura;
    const alturaNormalizada =
      alturaRaw === null || alturaRaw === undefined || String(alturaRaw).trim() === ''
        ? null
        : Number(alturaRaw);

    const horarios: HitoHorario[] = this.horariosArray.controls.map((ctrl) => ({
      dia: Number(ctrl.controls['dia'].value),
      hora_apertura: String(ctrl.controls['hora_apertura'].value),
      hora_cierre: String(ctrl.controls['hora_cierre'].value),
    }));

    const payload: HitoPayload = {
      nombre_hito: String(v.nombre_hito ?? '').trim(),
      nombre_estado: String(v.nombre_estado ?? ''),
      nombre_municipio: String(v.nombre_municipio ?? ''),
      nombre_parroquia: String(v.nombre_parroquia ?? ''),
      id_via: Number(v.id_via),
      estado_operativo: v.estado_operativo as EstadoHito,
      estado_conservacion: v.estado_conservacion as Conservacion,
      libre_acceso: Boolean(v.libre_acceso),
      latitud: Number(v.latitud),
      longitud: Number(v.longitud),
      elevacion: Number(v.elevacion),
      altura_estructura: alturaNormalizada,
      categorias: (v.categorias ?? []).map((id) => Number(id)),
      horarios,
    };

    this.saving.set(true);
    try {
      if (this.data.mode === 'create') {
        await this.hitoService.crear(payload);
        this.notify.success('Hito turístico creado correctamente.');
      } else if (this.data.hito) {
        await this.hitoService.actualizar(this.data.hito.id_hito, payload);
        this.notify.success('Hito turístico actualizado correctamente.');
      }
      this.dialogRef.close(true);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.saving.set(false);
    }
  }
}

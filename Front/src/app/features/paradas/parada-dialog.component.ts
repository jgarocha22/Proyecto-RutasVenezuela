import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatDividerModule } from '@angular/material/divider';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { MatSelectModule } from '@angular/material/select';
import { HitoVista } from '../../core/services/hito.service';
import { NotificationService } from '../../core/services/notification.service';
import {
  EstadoParada,
  ModalidadTransporte,
  NivelAdecuacion,
  ParadaPayload,
  ParadaService,
  ParadaVista,
} from '../../core/services/parada.service';
import { Territorio } from '../../core/services/territorio.service';
import { Via } from '../../core/services/via.service';

export interface ParadaDialogData {
  mode: 'create' | 'edit';
  parada?: ParadaVista;
  territorios: Territorio[];
  vias: Via[];
  hitos: HitoVista[];
}

export const MODALIDADES: { value: ModalidadTransporte; label: string }[] = [
  { value: 'autobus', label: 'Autobús' },
  { value: 'metro', label: 'Metro' },
  { value: 'transporte_por_cable', label: 'Transporte por cable' },
  { value: 'embarcadero_lacustre', label: 'Embarcadero lacustre' },
  { value: 'embarcadero_costero', label: 'Embarcadero costero' },
];

export const ADECUACIONES: { value: NivelAdecuacion; label: string }[] = [
  { value: 'no_adaptada', label: 'No adaptada' },
  { value: 'parcialmente_adaptada', label: 'Parcialmente adaptada' },
  { value: 'adaptada', label: 'Adaptada' },
];

export const ESTADOS_PARADA: { value: EstadoParada; label: string }[] = [
  { value: 'activa', label: 'Activa' },
  { value: 'en_mantenimiento', label: 'En mantenimiento' },
  { value: 'fuera_de_servicio', label: 'Fuera de servicio' },
];

@Component({
  selector: 'app-parada-dialog',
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
  templateUrl: './parada-dialog.component.html',
  styleUrl: './parada-dialog.component.scss',
})
export class ParadaDialogComponent implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly paradaService = inject(ParadaService);
  private readonly notify = inject(NotificationService);
  readonly dialogRef = inject(MatDialogRef<ParadaDialogComponent, boolean>);
  readonly data = inject<ParadaDialogData>(MAT_DIALOG_DATA);

  readonly modalidades = MODALIDADES;
  readonly adecuaciones = ADECUACIONES;
  readonly estadosParada = ESTADOS_PARADA;

  readonly loadingDetalle = signal(false);
  readonly saving = signal(false);

  readonly form = this.fb.group({
    codigo_terminal: [
      {
        value: this.data.parada?.codigo_terminal ?? '',
        disabled: this.data.mode === 'edit',
      },
      [Validators.required],
    ],
    nombre: [this.data.parada?.nombre ?? '', [Validators.required]],
    nombre_estado: [this.data.parada?.nombre_estado ?? '', [Validators.required]],
    nombre_municipio: [this.data.parada?.nombre_municipio ?? '', [Validators.required]],
    modalidad_transporte: [
      (this.data.parada?.modalidad_transporte ?? 'autobus') as ModalidadTransporte,
      [Validators.required],
    ],
    nivel_adecuacion: [
      (this.data.parada?.nivel_adecuacion ?? 'adaptada') as NivelAdecuacion,
      [Validators.required],
    ],
    estado_disponibilidad: [
      (this.data.parada?.estado_disponibilidad ?? 'activa') as EstadoParada,
      [Validators.required],
    ],
    tarifa_basica: [this.data.parada?.tarifa_basica ?? (0 as number | null), [Validators.required]],
    frecuencia_promedio: [
      this.data.parada?.frecuencia_promedio ?? (15 as number | null),
      [Validators.required],
    ],
    capacidad_maxima_aforo: [
      this.data.parada?.capacidad_maxima_aforo ?? (50 as number | null),
      [Validators.required],
    ],
    hora_apertura: [
      this.data.parada?.hora_apertura ? this.data.parada.hora_apertura.slice(0, 5) : '05:00',
      [Validators.required],
    ],
    hora_cierre: [
      this.data.parada?.hora_cierre ? this.data.parada.hora_cierre.slice(0, 5) : '22:00',
      [Validators.required],
    ],
    latitud: [this.data.parada?.latitud ?? (null as number | null), [Validators.required]],
    longitud: [this.data.parada?.longitud ?? (null as number | null), [Validators.required]],
    elevacion: [null as number | null, [Validators.required]],
    techo_marquesina: [false],
    iluminacion_nocturna: [false],
    taquilla: [false],
    vigilancia: [false],
    estacionamiento_transferencia: [false],
    resguardo_bicicletas: [false],
    vias: [[] as number[]],
    hitos: [[] as number[]],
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

  readonly viasDisponibles = computed(() => {
    const est = this.estadoSeleccionado();
    const mun = this.municipioSeleccionado();
    if (est && mun) {
      const locales = this.data.vias.filter(
        (v) => v.nombre_estado === est && v.nombre_municipio === mun,
      );
      if (locales.length > 0) return locales;
    }
    return this.data.vias;
  });

  readonly hitosDisponibles = computed(() => {
    const est = this.estadoSeleccionado();
    const mun = this.municipioSeleccionado();
    if (est && mun) {
      const locales = this.data.hitos.filter(
        (h) => h.nombre_estado === est && h.nombre_municipio === mun,
      );
      if (locales.length > 0) return locales;
    }
    return this.data.hitos;
  });

  ngOnInit(): void {
    if (this.data.mode === 'edit' && this.data.parada) {
      this.cargarDetalleEdicion(this.data.parada.codigo_terminal);
    }
  }

  onEstadoChange(estado: string): void {
    const munActual = this.form.controls.nombre_municipio.value;
    const existeMun = this.data.territorios.some(
      (t) => t.nombre_estado === estado && t.nombre_municipio === munActual,
    );
    if (!existeMun) {
      this.form.controls.nombre_municipio.setValue('');
    }
  }

  private async cargarDetalleEdicion(codigoTerminal: string): Promise<void> {
    this.loadingDetalle.set(true);
    try {
      const d = await this.paradaService.obtenerDetalleEdicion(codigoTerminal);
      this.form.patchValue({
        elevacion: d.elevacion,
        techo_marquesina: d.techo_marquesina,
        iluminacion_nocturna: d.iluminacion_nocturna,
        taquilla: d.taquilla,
        vigilancia: d.vigilancia,
        estacionamiento_transferencia: d.estacionamiento_transferencia,
        resguardo_bicicletas: d.resguardo_bicicletas,
        vias: d.viasIds,
        hitos: d.hitosIds,
      });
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
    const payload: ParadaPayload = {
      codigo_terminal: String(v.codigo_terminal ?? '').trim(),
      nombre: String(v.nombre ?? '').trim(),
      nombre_estado: String(v.nombre_estado ?? ''),
      nombre_municipio: String(v.nombre_municipio ?? ''),
      modalidad_transporte: v.modalidad_transporte as ModalidadTransporte,
      nivel_adecuacion: v.nivel_adecuacion as NivelAdecuacion,
      estado_disponibilidad: v.estado_disponibilidad as EstadoParada,
      tarifa_basica: Number(v.tarifa_basica),
      frecuencia_promedio: Number(v.frecuencia_promedio),
      capacidad_maxima_aforo: Number(v.capacidad_maxima_aforo),
      hora_apertura: String(v.hora_apertura ?? ''),
      hora_cierre: String(v.hora_cierre ?? ''),
      latitud: Number(v.latitud),
      longitud: Number(v.longitud),
      elevacion: Number(v.elevacion),
      techo_marquesina: Boolean(v.techo_marquesina),
      iluminacion_nocturna: Boolean(v.iluminacion_nocturna),
      taquilla: Boolean(v.taquilla),
      vigilancia: Boolean(v.vigilancia),
      estacionamiento_transferencia: Boolean(v.estacionamiento_transferencia),
      resguardo_bicicletas: Boolean(v.resguardo_bicicletas),
      vias: (v.vias ?? []).map((id) => Number(id)),
      hitos: (v.hitos ?? []).map((id) => Number(id)),
    };

    this.saving.set(true);
    try {
      if (this.data.mode === 'create') {
        await this.paradaService.crear(payload);
        this.notify.success('Parada de transporte creada correctamente.');
      } else if (this.data.parada) {
        await this.paradaService.actualizar(this.data.parada.codigo_terminal, payload);
        this.notify.success('Parada de transporte actualizada correctamente.');
      }
      this.dialogRef.close(true);
    } catch (err) {
      this.notify.error(err);
    } finally {
      this.saving.set(false);
    }
  }
}

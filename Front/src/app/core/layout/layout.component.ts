import { BreakpointObserver } from '@angular/cdk/layout';
import { Component, computed, inject, signal } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { MatButtonModule } from '@angular/material/button';
import { MatDividerModule } from '@angular/material/divider';
import { MatIconModule } from '@angular/material/icon';
import { MatListModule } from '@angular/material/list';
import { MatSidenavModule } from '@angular/material/sidenav';
import { MatToolbarModule } from '@angular/material/toolbar';
import { RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { map } from 'rxjs';

interface NavItem {
  label: string;
  route: string;
  icon: string;
}

interface NavGroup {
  title: string;
  items: NavItem[];
}

@Component({
  selector: 'app-layout',
  imports: [
    RouterOutlet,
    RouterLink,
    RouterLinkActive,
    MatSidenavModule,
    MatToolbarModule,
    MatListModule,
    MatIconModule,
    MatButtonModule,
    MatDividerModule,
  ],
  templateUrl: './layout.component.html',
  styleUrl: './layout.component.scss',
})
export class LayoutComponent {
  private readonly breakpointObserver = inject(BreakpointObserver);

  readonly isMobile = toSignal(
    this.breakpointObserver.observe('(max-width: 960px)').pipe(map((r) => r.matches)),
    { initialValue: false },
  );

  private readonly desktopOpen = signal(true);
  private readonly mobileOpen = signal(false);

  readonly sidenavMode = computed(() => (this.isMobile() ? 'over' : 'side'));
  readonly sidenavOpened = computed(() =>
    this.isMobile() ? this.mobileOpen() : this.desktopOpen(),
  );

  readonly navGroups: NavGroup[] = [
    {
      title: 'Principal',
      items: [{ label: 'Inicio', route: '/inicio', icon: 'home' }],
    },
    {
      title: 'Gestión (CRUD)',
      items: [
        { label: 'Territorio', route: '/territorio', icon: 'map' },
        { label: 'Categorías', route: '/categorias', icon: 'category' },
        { label: 'Hitos turísticos', route: '/hitos', icon: 'place' },
        { label: 'Eventos temporales', route: '/eventos', icon: 'event' },
        { label: 'Puntos de anclaje 3D', route: '/anclajes', icon: 'view_in_ar' },
        { label: 'Paradas de transporte', route: '/paradas', icon: 'directions_bus' },
      ],
    },
    {
      title: 'Consultas',
      items: [
        { label: 'CON-01 · Ficha de hito', route: '/consultas/ficha-hito', icon: 'fact_check' },
        { label: 'CON-02 · Rutas por zona', route: '/consultas/rutas-zona', icon: 'route' },
        {
          label: 'CON-04 · Evaluaciones de ruta',
          route: '/consultas/evaluaciones-ruta',
          icon: 'star_rate',
        },
        { label: 'CON-05 · Recursos 3D', route: '/consultas/recursos-3d', icon: 'radar' },
        {
          label: 'CON-07 · Validar credencial',
          route: '/consultas/validar-credencial',
          icon: 'qr_code_scanner',
        },
        {
          label: 'FVA-01 · Progreso visitante',
          route: '/consultas/progreso-visitante',
          icon: 'military_tech',
        },

        // FVA-03 - Alertas por Ruta
        // Autor: Luis Godoy
        {
          label: 'FVA-03 · Alertas por Ruta',
          route: '/consultas/alertas-ruta',
          icon: 'notifications_active',
        },

      ],
    },
    {
      title: 'Reportes',
      items: [
        {
          label: 'REP-01 · Afluencia por hito',
          route: '/reportes/afluencia-hito',
          icon: 'bar_chart',
        },
        {
          label: 'REP-04 · Experiencias del guía',
          route: '/reportes/experiencias-guia',
          icon: 'assignment_ind',
        },
        {
          label: 'REP-06 · Rutas mejor evaluadas',
          route: '/reportes/rutas-mejor-evaluadas',
          icon: 'leaderboard',
        },
      ],
    },
  ];

  toggleSidenav(): void {
    if (this.isMobile()) {
      this.mobileOpen.update((v) => !v);
    } else {
      this.desktopOpen.update((v) => !v);
    }
  }

  onSidenavOpenedChange(opened: boolean): void {
    if (this.isMobile()) {
      this.mobileOpen.set(opened);
    } else {
      this.desktopOpen.set(opened);
    }
  }

  onNavItemClick(): void {
    if (this.isMobile()) {
      this.mobileOpen.set(false);
    }
  }
}

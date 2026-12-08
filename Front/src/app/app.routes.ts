import { Routes } from '@angular/router';
import { LayoutComponent } from './core/layout/layout.component';

export const routes: Routes = [
  {
    path: '',
    component: LayoutComponent,
    children: [
      { path: '', pathMatch: 'full', redirectTo: 'inicio' },
      {
        path: 'inicio',
        loadComponent: () =>
          import('./features/inicio/inicio.component').then((m) => m.InicioComponent),
      },
      {
        path: 'territorio',
        loadComponent: () =>
          import('./features/territorio/territorio-page.component').then(
            (m) => m.TerritorioPageComponent,
          ),
      },
      {
        path: 'categorias',
        loadComponent: () =>
          import('./features/categorias/categorias-page.component').then(
            (m) => m.CategoriasPageComponent,
          ),
      },
      {
        path: 'hitos',
        loadComponent: () =>
          import('./features/hitos/hitos-page.component').then((m) => m.HitosPageComponent),
      },
      {
        path: 'eventos',
        loadComponent: () =>
          import('./features/eventos/eventos-page.component').then(
            (m) => m.EventosPageComponent,
          ),
      },
      {
        path: 'anclajes',
        loadComponent: () =>
          import('./features/anclajes/anclajes-page.component').then(
            (m) => m.AnclajesPageComponent,
          ),
      },
      {
        path: 'paradas',
        loadComponent: () =>
          import('./features/paradas/paradas-page.component').then(
            (m) => m.ParadasPageComponent,
          ),
      },
      {
        path: 'consultas',
        children: [
          { path: '', pathMatch: 'full', redirectTo: 'ficha-hito' },
          {
            path: 'ficha-hito',
            loadComponent: () =>
              import('./features/consultas/con01-ficha-hito.component').then(
                (m) => m.Con01FichaHitoComponent,
              ),
          },
          {
            path: 'rutas-zona',
            loadComponent: () =>
              import('./features/consultas/con02-rutas-zona.component').then(
                (m) => m.Con02RutasZonaComponent,
              ),
          },
          {
            path: 'evaluaciones-ruta',
            loadComponent: () =>
              import('./features/consultas/con04-evaluaciones-ruta.component').then(
                (m) => m.Con04EvaluacionesRutaComponent,
              ),
          },
          {
            path: 'recursos-3d',
            loadComponent: () =>
              import('./features/consultas/con05-recursos-3d.component').then(
                (m) => m.Con05Recursos3dComponent,
              ),
          },
          {
            path: 'validar-credencial',
            loadComponent: () =>
              import('./features/consultas/con07-validar-credencial.component').then(
                (m) => m.Con07ValidarCredencialComponent,
              ),
          },
          {
            path: 'progreso-visitante',
            loadComponent: () =>
              import('./features/consultas/fva01-progreso-visitante.component').then(
                (m) => m.Fva01ProgresoVisitanteComponent,
              ),
          },

          // FVA-03 - Alertas por Ruta
          // Autor: Luis Godoy
          {
            path: 'alertas-ruta',
            loadComponent: () =>
              import('./features/consultas/fva03-rutas-viajes').then(
                (m) => m.Fva03AlertasRutaComponent,
              ),
          },

        ],
      },
      {
        path: 'reportes',
        children: [
          { path: '', pathMatch: 'full', redirectTo: 'afluencia-hito' },
          {
            path: 'afluencia-hito',
            loadComponent: () =>
              import('./features/reportes/rep01-afluencia-hito.component').then(
                (m) => m.Rep01AfluenciaHitoComponent,
              ),
          },
          {
            path: 'experiencias-guia',
            loadComponent: () =>
              import('./features/reportes/rep04-experiencias-guia.component').then(
                (m) => m.Rep04ExperienciasGuiaComponent,
              ),
          },
          {
            path: 'rutas-mejor-evaluadas',
            loadComponent: () =>
              import('./features/reportes/rep06-rutas-mejor-evaluadas.component').then(
                (m) => m.Rep06RutasMejorEvaluadasComponent,
              ),
          },
        ],
      },
    ],
  },
  { path: '**', redirectTo: 'inicio' },
];

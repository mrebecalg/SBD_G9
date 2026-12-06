from typing import Dict

from fastapi import APIRouter, Depends, status

from app.core.database import get_db
from app.core.security import get_current_user
from app.modules.usuarios import service
from app.modules.usuarios.schemas import (
    ComercioRegistroRequest,
    GuiaRegistroRequest,
    InstitucionRegistroRequest,
    LoginRequest,
    PerfilUsuarioResponse,
    RegistroResponse,
    TokenResponse,
    VisitanteRegistroRequest,
)

router = APIRouter(prefix="/api/auth", tags=["Autenticacion y Usuarios"])


@router.post(
    "/register/visitante",
    response_model=RegistroResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_visitante(
    payload: VisitanteRegistroRequest,
    conn=Depends(get_db),
):
    return service.registrar_visitante(conn, payload)


@router.post(
    "/register/guia",
    response_model=RegistroResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_guia(
    payload: GuiaRegistroRequest,
    conn=Depends(get_db),
):
    return service.registrar_guia(conn, payload)


@router.post(
    "/register/comercio",
    response_model=RegistroResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_comercio(
    payload: ComercioRegistroRequest,
    conn=Depends(get_db),
):
    return service.registrar_comercio(conn, payload)


@router.post(
    "/register/institucion",
    response_model=RegistroResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_institucion(
    payload: InstitucionRegistroRequest,
    conn=Depends(get_db),
):
    return service.registrar_institucion(conn, payload)


@router.post("/login", response_model=TokenResponse)
def login(
    payload: LoginRequest,
    conn=Depends(get_db),
):
    return service.autenticar_usuario(conn, payload)


@router.get("/me", response_model=PerfilUsuarioResponse)
def me(
    current_user: Dict[str, str] = Depends(get_current_user),
    conn=Depends(get_db),
):
    return service.obtener_perfil_completo(
        conn,
        id_usuario=current_user["id_usuario"],
        rol=current_user["rol"],
    )

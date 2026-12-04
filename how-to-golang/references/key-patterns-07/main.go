// source: how-to-golang/references//home/lars/projects/SKILLS/how-to-golang/references/key-patterns block #7
import (
    "net/http"

    "github.com/danielgtaylor/huma/v2"
    "github.com/danielgtaylor/huma/v2/adapters/humago"
)

router := http.NewServeMux()
api := humago.New(router, huma.DefaultConfig("My API", "1.0.0"))

huma.Register(api, huma.Operation{
    Method: http.MethodPost,
    Path:   "/users",
}, CreateUserHandler)

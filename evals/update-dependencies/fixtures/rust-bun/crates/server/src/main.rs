use clap::Parser;
use serde::{Deserialize, Serialize};
use tokio::io::AsyncWriteExt;
use tokio::net::TcpListener;

#[derive(Parser, Debug)]
#[clap(name = "server", version, about = "Tiny health-check server")]
struct Args {
    /// Address to listen on
    #[clap(short, long, default_value = "127.0.0.1:8080")]
    addr: String,

    /// Print the health payload and exit
    #[clap(long, action)]
    once: bool,
}

#[derive(Serialize, Deserialize, Debug, PartialEq)]
struct Health {
    status: String,
    version: String,
}

fn health() -> Health {
    Health {
        status: "ok".into(),
        version: env!("CARGO_PKG_VERSION").into(),
    }
}

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    let args = Args::parse();
    let body = serde_json::to_string(&health())?;
    if args.once {
        println!("{body}");
        return Ok(());
    }
    let listener = TcpListener::bind(&args.addr).await?;
    loop {
        let (mut socket, _) = listener.accept().await?;
        let body = body.clone();
        tokio::spawn(async move {
            let response = format!(
                "HTTP/1.1 200 OK\r\ncontent-type: application/json\r\ncontent-length: {}\r\n\r\n{}",
                body.len(),
                body
            );
            let _ = socket.write_all(response.as_bytes()).await;
        });
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn health_round_trips() {
        let json = serde_json::to_string(&health()).unwrap();
        let back: Health = serde_json::from_str(&json).unwrap();
        assert_eq!(back, health());
    }

    #[test]
    fn parses_args() {
        let args = Args::parse_from(["server", "--addr", "0.0.0.0:9000", "--once"]);
        assert_eq!(args.addr, "0.0.0.0:9000");
        assert!(args.once);
    }
}
